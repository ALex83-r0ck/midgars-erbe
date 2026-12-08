class_name War
extends RefCounted
## Krieger, Raubzüge und Angriffe auf die eigene Insel.
## Erst als Jarl verfügbar. Niederlagen kosten Vorräte und Leute, aber nie Gebäude:
## wer offline angegriffen wird, soll kein abgebranntes Dorf vorfinden.

const FIRST_ATTACK := 900.0     ## Sekunden nach dem Jarl-Titel bis zum ersten Angriff
const ATTACK_GAP := 900.0       ## Mindestabstand zwischen Angriffen (+ bis zu 600 s Zufall)
const WARN := 60.0              ## Vorwarnzeit, mit Wachturm doppelt
const UPKEEP := 0.1             ## Nahrung pro Krieger und Sekunde (wie ein Bewohner)


static func _sum(st: GameState, key: String) -> int:
	var s := 0
	for i in st.b.size():
		var v: Array = Economy.bdef(st.b[i]).get(key, []) if st.b[i] != "" else []
		if v.size() > 0:
			s += int(v[Economy.level(st, i) - 1])
	return s


static func cap(st: GameState) -> int:
	return _sum(st, "warriors")


static func crew(st: GameState) -> int:
	return _sum(st, "crew")


static func towers(st: GameState) -> int:
	return _sum(st, "defense")


static func away(st: GameState) -> int:
	return int(st.raid.get("n", 0))


static func home(st: GameState) -> int:
	return st.warriors - away(st)


## Kampfkraft eines Kriegers: Thor und die Einherjar machen sie stärker.
static func mult(st: GameState) -> float:
	return (1.0 + 0.15 * st.gods.thor) * (1.0 + 0.1 * st.einherjar)


## Siegchance. Quadratisch, damit Überlegenheit deutlich zählt, Glück aber möglich bleibt.
static func odds(power: float, strength: float) -> float:
	if power <= 0.0:
		return 0.0
	return power * power / (power * power + strength * strength)


static func _roll(st: GameState) -> float:
	st.rng_n += 1
	var r := WorldGen.Lcg.new(st.world_seed * 7 + st.rng_n * 7919)
	r.next()
	return r.next()


# ---------- Krieger ----------

static func recruit_cost(n: int) -> Dictionary:
	return {"nahrung": 15 * n, "holz": 5 * n}


static func can_recruit(st: GameState, n: int) -> bool:
	return Saga.is_jarl(st) and n > 0 and st.pop - n >= 2.0 and st.warriors + n <= cap(st) and Economy.afford(st, recruit_cost(n))


static func recruit(st: GameState, n: int) -> bool:
	if not can_recruit(st, n):
		return false
	Economy.pay(st, recruit_cost(n))
	st.pop -= n
	st.warriors += n
	Economy.log_msg(st, "%d Leute greifen zur Axt. Die Felder vermissen sie, die Kriegerhalle nicht." % n)
	return true


# ---------- Raubzüge ----------

static func raid_time(st: GameState, id: String) -> float:
	var t := float(Content.raids[id].time)
	if st.origin == "fisher" and Saga.is_jarl(st):
		t *= 0.8
	return t


static func max_crew(st: GameState) -> int:
	return mini(home(st), crew(st))


static func can_raid(st: GameState, id: String, n: int) -> bool:
	return Saga.is_jarl(st) and Content.raids.has(id) and st.raid.is_empty() and n >= 1 and n <= max_crew(st)


static func send_raid(st: GameState, id: String, n: int) -> bool:
	if not can_raid(st, id, n):
		return false
	st.raid = {"id": id, "n": n, "end": st.clock + raid_time(st, id)}
	Economy.log_msg(st, "Das Langschiff legt ab: %d Krieger nach %s." % [n, Content.raids[id].name])
	st.world_dirty = true
	return true


static func _raid_return(st: GameState) -> void:
	var id: String = st.raid.id
	var n: int = st.raid.n
	var d: Dictionary = Content.raids[id]
	var s := float(d.strength)
	var power := n * mult(st)
	var won := _roll(st) < odds(power, s)
	var lost := 0
	var msg := ""
	if won:
		lost = mini(n - 1, roundi(n * 0.4 * s / (power + s) * _roll(st)))
		var f := clampf(power / s, 0.5, 1.5) * (1.0 + 0.5 * (st.cycle - 1))
		var parts: Array[String] = []
		for r in d.loot:
			var v := roundi(float(d.loot[r]) * f)
			st.res[r] += v
			parts.append("%d %s" % [v, Economy.RES_NAME[r]])
		st.raids_won += 1
		var flag: String = d.get("flag", "")
		if flag != "" and not (flag in st.flags):
			st.flags.append(flag)
		msg = "%s Beute: %s." % [d.win, ", ".join(parts)]
	else:
		lost = ceili(n * 0.5)
		msg = d.lose
	st.warriors -= lost
	if lost > 0:
		msg += " %d Krieger kehren nicht zurück." % lost
	st.raid = {}
	st.world_dirty = true
	Economy.log_msg(st, msg)
	st.events.append(msg)


# ---------- Verteidigung ----------

static func defense(st: GameState) -> float:
	return home(st) * mult(st) + towers(st) + 1.0   # +1: du selbst


static func attack_strength(st: GameState) -> float:
	var s := 3.0 + 2.0 * st.attacks_seen + 2.0 * (st.cycle - 1)
	if "vorposten" in st.flags:
		s += 6.0
	return s


static func warn_time(st: GameState) -> float:
	return WARN * (2.0 if towers(st) > 0 else 1.0)


## Angriff steht unmittelbar bevor (Segel sind zu sehen)?
static func warned(st: GameState) -> bool:
	return not st.attack.is_empty() and st.clock >= float(st.attack.at) - warn_time(st)


static func _resolve_attack(st: GameState) -> void:
	var s: float = st.attack.str
	var d := defense(st)
	var won := _roll(st) < odds(d, s)
	var msg := ""
	if won:
		var lost := mini(home(st), roundi(home(st) * 0.3 * s / (d + s) * _roll(st)))
		st.warriors -= lost
		st.res.glaube += roundi(5.0 + s)
		msg = "Ulfrs Männer laufen auf den Strand und gleich wieder zurück. Die Götter haben zugesehen: +%d Glaube." % roundi(5.0 + s)
		if lost > 0:
			msg += " %d eurer Krieger sind gefallen." % lost
	else:
		var lost := ceili(home(st) * 0.3)
		st.warriors -= lost
		var parts: Array[String] = []
		for r in ["nahrung", "holz", "stein"]:
			var v := floori(st.res[r] * 0.2)
			st.res[r] -= v
			if v > 0:
				parts.append("%d %s" % [v, Economy.RES_NAME[r]])
		st.pop = maxf(1.0, st.pop - 1.0)
		msg = "Ulfrs Männer plündern die Vorratshäuser (%s) und verschleppen jemanden. Die Häuser lassen sie stehen; sie wollen wiederkommen." % (", ".join(parts) if parts.size() > 0 else "viel war nicht da")
		if lost > 0:
			msg += " %d Krieger sind gefallen." % lost
	st.attacks_seen += 1
	st.attack = {}
	st.next_attack = st.clock + ATTACK_GAP + _roll(st) * 600.0
	st.world_dirty = true
	Economy.log_msg(st, msg)
	st.events.append(msg)


static func tick(st: GameState, dt: float) -> void:
	if not Saga.is_jarl(st):
		return
	if not st.raid.is_empty() and st.clock >= float(st.raid.end):
		_raid_return(st)
	if st.next_attack <= 0.0:
		st.next_attack = st.clock + FIRST_ATTACK
	if st.attack.is_empty() and st.clock >= st.next_attack - warn_time(st):
		st.attack = {"at": st.next_attack, "str": attack_strength(st), "warned": false}
	if st.attack.is_empty():
		return
	if not st.attack.warned and warned(st):
		st.attack.warned = true
		var msg := "Segel am Horizont! Ulfrs Schiffe landen in %d Sekunden." % roundi(float(st.attack.at) - st.clock)
		Economy.log_msg(st, msg)
		st.events.append(msg)
		st.world_dirty = true
	if st.clock >= float(st.attack.at):
		_resolve_attack(st)
