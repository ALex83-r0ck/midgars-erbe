class_name Saga
extends RefCounted
## Der Weg der Spielfigur zum Jarl: Aufgaben mit Wartezeit und Entscheidungen.
## Solange die Figur noch nicht Jarl ist, baut der alte Jarl (eine Spielfigur ohne Spieler) das Dorf.
## Ohne gewählte Herkunft (origin == "") gilt man als Jarl: freies Bauen, z. B. in Tests.

const NPC_INTERVAL := 25.0


static func data(st: GameState) -> Dictionary:
	return Content.sagas.get(st.origin, {})


static func is_jarl(st: GameState) -> bool:
	if st.origin == "":
		return true
	var d := data(st)
	return d.is_empty() or st.rank >= (d.ranks as Array).size() - 1


static func rank_name(st: GameState) -> String:
	var d := data(st)
	if d.is_empty():
		return "Jarlin" if st.female else "Jarl"
	var names: Array = d.ranks_f if st.female else d.ranks
	return names[mini(st.rank, names.size() - 1)]


## Neue Figur mit gewählter Herkunft beginnen.
static func begin(st: GameState, origin_id: String, female: bool) -> void:
	st.origin = origin_id
	st.female = female
	st.rank = 0
	st.quest = 0
	st.quest_end = -1.0
	st.flags.clear()
	st.npc_t = 0.0
	var god: String = data(st).get("god", "")
	if god != "":
		st.favor[god] = 0.0
	var intro: String = data(st).get("intro", "")
	if intro != "":
		Economy.log_msg(st, intro)


## Aktuelle Aufgabe, leer wenn keine mehr offen ist.
static func quest(st: GameState) -> Dictionary:
	var qs: Array = data(st).get("quests", [])
	return qs[st.quest] if st.quest < qs.size() else {}


## "none", "blocked", "open", "running" oder "done"
static func status(st: GameState) -> String:
	var q := quest(st)
	if q.is_empty():
		return "none"
	if st.quest_end >= 0.0:
		return "done" if st.clock >= st.quest_end else "running"
	return "open" if missing(st) == "" else "blocked"


## Warum die Aufgabe nicht beginnen kann ("" = sie kann).
static func missing(st: GameState) -> String:
	var q := quest(st)
	var need: String = q.get("needs_building", "")
	if need != "" and Economy.count(st, need) == 0:
		return "Es fehlt: %s." % Economy.bdef(need).name
	if not Economy.afford(st, q.get("cost", {})):
		return "Nicht genug Vorräte."
	return ""


static func remaining(st: GameState) -> float:
	return maxf(0.0, st.quest_end - st.clock) if st.quest_end >= 0.0 else 0.0


static func start(st: GameState) -> bool:
	if status(st) != "open":
		return false
	var q := quest(st)
	Economy.pay(st, q.get("cost", {}))
	st.quest_end = st.clock + float(q.get("time", 30))
	Economy.log_msg(st, "Aufgabe begonnen: %s" % q.title)
	return true


static func choice_ok(st: GameState, c: Dictionary) -> bool:
	var need: Dictionary = c.get("need_favor", {})
	for g in need:
		if float(st.favor.get(g, 0.0)) < float(need[g]):
			return false
	return true


## Wendet eine Entscheidung an. Gibt den Ausgang als Text zurück, "" wenn es nicht ging.
static func choose(st: GameState, idx: int) -> String:
	if status(st) != "done":
		return ""
	var q := quest(st)
	var choices: Array = q.get("choices", [])
	if idx < 0 or idx >= choices.size() or not choice_ok(st, choices[idx]):
		return ""
	var c: Dictionary = choices[idx]
	var res: Dictionary = c.get("res", {})
	for r in res:
		st.res[r] = maxf(0.0, st.res[r] + float(res[r]))
	var fav: Dictionary = c.get("favor", {})
	for g in fav:
		st.favor[g] = float(st.favor.get(g, 0.0)) + float(fav[g])
	if c.has("pop"):
		st.pop = maxf(1.0, st.pop + float(c.pop))
	var text: String = c.get("outcome", "")
	var bonus: String = c.get("bonus_flag", "")
	if bonus != "" and bonus in st.flags:
		text = "%s %s" % [c.get("bonus_text", ""), text]
	var flag: String = c.get("flag", "")
	if flag != "" and not (flag in st.flags):
		st.flags.append(flag)
	if q.get("rank_up", false):
		st.rank += 1
	st.quest += 1
	st.quest_end = -1.0
	Economy.log_msg(st, text)
	if q.get("rank_up", false):
		var msg := "Du bist jetzt %s." % rank_name(st)
		if is_jarl(st):
			msg += " Das Dorf gehört dir. Ab jetzt baust du."
		Economy.log_msg(st, msg)
		st.events.append(msg)
	st.routes_dirty = true
	return text


## Läuft in jedem Zeitschritt: meldet erledigte Aufgaben und lässt den alten Jarl bauen.
static func tick(st: GameState, dt: float) -> void:
	if st.quest_end >= 0.0 and st.clock >= st.quest_end and st.clock - dt < st.quest_end:
		var msg := "Aufgabe erledigt: %s. Entscheide, wie es weitergeht." % quest(st).get("title", "")
		Economy.log_msg(st, msg)
		st.events.append(msg)
	if is_jarl(st):
		return
	st.npc_t += dt
	while st.npc_t >= NPC_INTERVAL:
		st.npc_t -= NPC_INTERVAL
		npc_build(st)


## Was würde der alte Jarl als Nächstes bauen? Einfache, nachvollziehbare Regeln:
## erst Essen, dann Wohnraum nur wenn Arbeit wartet, dann Grundversorgung, dann reihum Produktion.
static func npc_choice(st: GameState) -> String:
	var c := Economy.calc(st)
	var idle: float = st.pop - c.need
	if c.rate.nahrung < 0.3:
		return "fish" if Economy.count(st, "fish") < 2 and Economy.best_tile(st, "fish") >= 0 else "farm"
	if c.eff < 1.0 and st.pop >= c.cap - 0.5:
		return "hut"
	for need in [["wood", 2], ["quarry", 1], ["temple", 1]]:
		if Economy.count(st, need[0]) < need[1] and Economy.best_tile(st, need[0]) >= 0:
			return need[0]
	if idle < 1.0 and st.pop >= c.cap - 0.5:
		return "hut"
	var cycle := ["farm", "wood", "quarry", "fish"]
	for k in cycle.size():
		var t: String = cycle[(Economy.count(st, "farm") + k) % cycle.size()]
		if Economy.best_tile(st, t) >= 0:
			return t
	return "hut"


static func npc_build(st: GameState) -> bool:
	var t := npc_choice(st)
	var i := Economy.best_tile(st, t)
	if i < 0 or not Economy.place(st, i, t, true):
		return false
	var who: String = data(st).get("npc_jarl", "Der alte Jarl")
	Economy.log_msg(st, "%s lässt bauen: %s." % [who, Economy.bdef(t).name])
	st.world_dirty = true
	return true
