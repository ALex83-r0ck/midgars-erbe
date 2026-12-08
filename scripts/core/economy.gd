class_name Economy
extends RefCounted
## Alle Spielregeln: Erträge, Kosten, Bevölkerung, Wege, Späher, Götter, Ragnarök.
## Reine Funktionen auf einem GameState, ohne Grafik: dadurch testbar und offline simulierbar.

const RES := ["nahrung", "holz", "stein", "glaube"]
const RES_NAME := {"nahrung": "Nahrung", "holz": "Holz", "stein": "Stein", "glaube": "Glaube"}
const TERRAIN_NAME := {"meadow": "Wiese", "forest": "Wald", "mount": "Berg", "water": "Fjord"}
const MAX_LEVEL := 3
const ROAD := 50.0
const MAX_SCOUTS := 2
const RAGNAROK := 400.0
const LEVEL_MULT := [1.0, 1.8, 2.8]
const GOD_RES := {"nahrung": "freyr", "holz": "thor", "stein": "thor", "glaube": "odin"}


# ---------- Grundlagen ----------

static func bdef(t: String) -> Dictionary:
	return Content.buildings.get(t, {})


static func level(st: GameState, i: int) -> int:
	return maxi(1, st.lv[i])


static func count(st: GameState, t: String) -> int:
	return st.b.count(t)


static func cost(st: GameState, t: String, extra := 0) -> Dictionary:
	var o := {}
	var c: Dictionary = bdef(t).get("cost", {})
	for r in c:
		o[r] = ceili(c[r] * pow(1.15, count(st, t) + extra))
	return o


static func afford(st: GameState, c: Dictionary) -> bool:
	for r in c:
		if st.res[r] < c[r]:
			return false
	return true


static func pay(st: GameState, c: Dictionary, factor := -1.0) -> void:
	for r in c:
		st.res[r] += c[r] * factor


static func is_home(t: String) -> bool:
	return bdef(t).has("housing")


static func is_road(st: GameState, i: int) -> bool:
	return st.wear[i] >= ROAD and st.b[i] == ""


static func passable(st: GameState, i: int) -> bool:
	return st.seen[i] and (st.terrain[i] == "meadow" or st.terrain[i] == "forest") and st.poi.get(i, "") != "barrow"


static func next_to(st: GameState, i: int, terrain: String) -> int:
	return Grid.nb(i).filter(func(j): return st.terrain[j] == terrain).size()


static func valid(st: GameState, i: int, t: String) -> bool:
	if not st.seen[i] or st.terrain[i] != "meadow" or st.poi.has(i) or st.b[i] != "":
		return false
	return not bdef(t).get("coast", false) or next_to(st, i, "water") > 0


static func workers(st: GameState, i: int) -> int:
	var w := int(bdef(st.b[i]).get("workers", 0))
	return w + level(st, i) - 1 if w > 0 else 0


static func housing(st: GameState, i: int) -> int:
	var h: Array = bdef(st.b[i]).get("housing", [])
	return int(h[level(st, i) - 1]) if h.size() > 0 else 0


static func god_cost(st: GameState, g: String) -> int:
	return ceili(float(Content.gods[g].base_cost) * pow(1.7, st.gods[g]))


static func scout_cost(st: GameState) -> Dictionary:
	return {"nahrung": ceili(15.0 * pow(1.3, st.n_scout))}


static func valid_scout(st: GameState, i: int) -> bool:
	if st.seen[i] or st.scouts.any(func(s): return s.i == i):
		return false
	return Grid.nb(i).any(func(j): return st.seen[j])


static func upgrade_cost(st: GameState, i: int) -> Dictionary:
	var d := bdef(st.b[i])
	var bs: Dictionary = d.get("upgrade_base", d.get("cost", {}))
	var l := level(st, i)
	var o := {}
	for r in bs:
		o[r] = ceili(bs[r] * 3.0 * pow(l, 1.5))
	if not o.has("stein"):
		o["stein"] = ceili(8.0 * pow(l, 1.5))
	return o


# ---------- Erträge ----------

static func base_yield(st: GameState, i: int, t: String) -> Dictionary:
	var n: Array = Grid.nb(i)
	match t:
		"farm":
			return {"nahrung": 0.6 * (1.0 + 0.2 * n.filter(func(j): return st.b[j] == "farm").size())}
		"fish":
			var jarl_bonus := 1.25 if st.origin == "fisher" and Saga.is_jarl(st) else 1.0
			return {"nahrung": 0.4 * next_to(st, i, "water") * (1.0 + 0.25 * st.gods.njord) * jarl_bonus}
		"wood":
			return {"holz": 0.25 * next_to(st, i, "forest")}
		"quarry":
			return {"stein": 0.2 * next_to(st, i, "mount")}
		"temple":
			var homes := n.filter(func(j): return is_home(st.b[j])).size()
			var barrows := n.filter(func(j): return st.poi.get(j, "") == "barrow").size()
			var grove := n.any(func(j): return st.poi.get(j, "") == "grove")
			return {"glaube": (0.1 + 0.05 * homes + 0.1 * barrows) * (2.0 if grove else 1.0)}
	return {}


static func output(st: GameState, i: int, t: String) -> Dictionary:
	var y := base_yield(st, i, t)
	var hall := 0.0
	for j in Grid.nb(i):
		if st.b[j] == "hall":
			hall += 0.15 * level(st, j)
	var road := 1.1 if Grid.n4(i).any(func(j): return is_road(st, j)) else 1.0
	var m: float = (1.0 + hall) * (1.0 + 0.1 * st.einherjar) * LEVEL_MULT[level(st, i) - 1] * road
	for r in y:
		y[r] *= m * (1.0 + 0.15 * st.gods[GOD_RES[r]])
	return y


## Gesamtbilanz: g = Bruttoertrag, rate = Netto pro Sekunde, cap = Wohnraum, eff = Arbeitsquote.
static func calc(st: GameState) -> Dictionary:
	var cap := 0
	var need := 0
	var g := {"nahrung": 0.0, "holz": 0.0, "stein": 0.0, "glaube": 0.0}
	for i in st.b.size():
		var t := st.b[i]
		if t == "":
			continue
		cap += housing(st, i)
		need += workers(st, i)
		var y := output(st, i, t)
		for r in y:
			g[r] += y[r]
	cap = floori(cap * (1.0 + 0.1 * st.gods.freyja))
	var eff := minf(1.0, st.pop / need) if need > 0 else 1.0
	var rate := {}
	for r in RES:
		rate[r] = g[r] * eff
	rate.nahrung -= 0.1 * st.pop + War.UPKEEP * st.warriors
	return {"g": g, "rate": rate, "cap": cap, "need": need, "eff": eff}


static func _gsum(g: Dictionary) -> float:
	var s := 0.0
	for r in RES:
		s += g[r]
	return s


## Wie viel mehr würde ein Gebäude vom Typ t auf Feld i insgesamt bringen?
static func delta(st: GameState, i: int, t: String) -> float:
	var a := _gsum(calc(st).g)
	st.b[i] = t
	st.lv[i] = 1
	var b := _gsum(calc(st).g)
	st.b[i] = ""
	st.lv[i] = 0
	return b - a


static func upgrade_delta(st: GameState, i: int) -> Dictionary:
	var c0 := calc(st)
	st.lv[i] += 1
	var c1 := calc(st)
	st.lv[i] -= 1
	return {"yield": _gsum(c1.g) - _gsum(c0.g), "cap": c1.cap - c0.cap}


# ---------- Wege ----------

## Breitensuche über begehbare Felder. Gibt den Pfad inkl. Start und Ziel zurück, leer wenn keiner existiert.
static func path_find(st: GameState, from: int, goal: Callable) -> Array[int]:
	var prev: Array[int] = []
	prev.resize(st.b.size())
	prev.fill(-1)
	prev[from] = from
	var q: Array[int] = [from]
	var h := 0
	while h < q.size():
		var a := q[h]
		h += 1
		if a != from and goal.call(a):
			var p: Array[int] = [a]
			var c := a
			while c != from:
				c = prev[c]
				p.push_front(c)
			return p
		for nb in Grid.n4(a):
			if prev[nb] < 0 and passable(st, nb):
				prev[nb] = a
				q.append(nb)
	return []


static func compute_routes(st: GameState) -> void:
	st.routes.clear()
	st.slots.clear()
	for i in st.b.size():
		var w := workers(st, i)
		if w <= 0:
			continue
		var p := path_find(st, i, func(j): return is_home(st.b[j]))
		st.routes.append({"i": i, "p": p})
		for k in w:
			st.slots.append(i)
	st.routes_dirty = false


# ---------- Zeit ----------

static func tick(st: GameState, dt: float) -> void:
	st.clock += dt
	var c := calc(st)
	for r in RES:
		st.res[r] = maxf(0.0, st.res[r] + c.rate[r] * dt)
	st.cf += c.rate.glaube * dt
	if st.res.nahrung <= 0.0 and c.rate.nahrung < 0.0:
		st.pop = maxf(1.0, st.pop - 0.1 * dt)
	elif st.pop < c.cap:
		st.pop = minf(c.cap, st.pop + 0.15 * (1.0 + 0.1 * st.gods.freyr) * dt)
	if st.pop > c.cap:
		st.pop = maxf(1.0, c.cap)
	if st.routes_dirty:
		compute_routes(st)
	for rt in st.routes:
		var p: Array[int] = rt.p
		var w: float = workers(st, rt.i) * c.eff * 0.5 * dt
		for k in range(1, p.size() - 1):
			if st.b[p[k]] == "":
				st.wear[p[k]] = minf(100.0, st.wear[p[k]] + w)
	Saga.tick(st, dt)
	War.tick(st, dt)
	for k in range(st.scouts.size() - 1, -1, -1):
		var s: Dictionary = st.scouts[k]
		if st.clock >= s.at:
			st.scouts.remove_at(k)
			reveal(st, s.i, 1)
			log_msg(st, "Ein Späher kehrt mit Kunde aus dem Nebel zurück.")


## Lange Zeiträume (offline) in bis zu 3000 Schritten nachrechnen.
static func simulate(st: GameState, dt: float) -> void:
	if dt <= 2.0:
		tick(st, dt)
		return
	var n := mini(3000, ceili(dt))
	for k in n:
		tick(st, dt / n)


static func log_msg(st: GameState, m: String) -> void:
	st.saga.push_front(m)
	if st.saga.size() > 12:
		st.saga.resize(12)


static func reveal(st: GameState, c: int, rad: int) -> void:
	for i in st.b.size():
		if Grid.cheb(i, c) > rad or st.seen[i]:
			continue
		st.seen[i] = true
		st.revealed.append(i)
		var kind: String = st.poi.get(i, "")
		if kind == "barrow" and not st.looted.has(str(i)):
			st.looted[str(i)] = true
			var r := WorldGen.Lcg.new(st.world_seed + i)
			var m := 1.0 + 0.5 * (st.cycle - 1)
			var loot := {"holz": roundi((40 + r.next() * 40) * m), "stein": roundi((20 + r.next() * 30) * m), "glaube": roundi((10 + r.next() * 15) * m)}
			var parts: Array[String] = []
			for k in loot:
				st.res[k] += loot[k]
				parts.append("%d %s" % [loot[k], RES_NAME[k]])
			var msg := "Ein Hügelgrab! Die Späher bergen %s." % ", ".join(parts)
			log_msg(st, msg)
			st.events.append(msg)
		elif kind == "grove":
			var msg := "Ein heiliger Hain! Opferstätten daneben erzeugen doppelten Glauben."
			log_msg(st, msg)
			st.events.append(msg)
	st.routes_dirty = true


# ---------- Aktionen ----------

## Das Feld, auf dem ein Gebäude vom Typ t am meisten bringt, -1 wenn keins passt.
## Bei Hütten zählt die Nähe zum Langhaus, weil sie selbst nichts erzeugen.
static func best_tile(st: GameState, t: String) -> int:
	var best := -1
	var bv := -INF
	for i in st.b.size():
		if valid(st, i, t):
			var v := delta(st, i, t) - 0.01 * Grid.cheb(i, Grid.CENTER)
			if v > bv:
				bv = v
				best = i
	return best


static func auto_place(st: GameState, t: String) -> void:
	var best := best_tile(st, t)
	if best >= 0:
		st.b[best] = t
		st.lv[best] = 1


static func new_world(seed_value: int, cycle_value := 1, einherjar_value := 0) -> GameState:
	var st := GameState.fresh(seed_value, cycle_value, einherjar_value)
	for t in ["wood", "fish", "farm"]:
		auto_place(st, t)
	return st


## by_npc: der alte Jarl baut. Die Spielfigur darf erst als Jarl selbst bauen.
static func place(st: GameState, i: int, t: String, by_npc := false) -> bool:
	var c := cost(st, t)
	if not (by_npc or Saga.is_jarl(st)) or not valid(st, i, t) or not afford(st, c):
		return false
	pay(st, c)
	st.b[i] = t
	st.lv[i] = 1
	st.wear[i] = 0.0
	st.routes_dirty = true
	log_msg(st, "%s errichtet." % bdef(t).name)
	return true


static func upgrade(st: GameState, i: int) -> bool:
	if not Saga.is_jarl(st):
		return false
	if st.b[i] == "" or level(st, i) >= MAX_LEVEL:
		return false
	var c := upgrade_cost(st, i)
	if not afford(st, c):
		return false
	pay(st, c)
	st.lv[i] += 1
	st.routes_dirty = true
	log_msg(st, "%s auf Stufe %d ausgebaut." % [bdef(st.b[i]).name, st.lv[i]])
	return true


static func demolish(st: GameState, i: int) -> bool:
	if not Saga.is_jarl(st):
		return false
	var t := st.b[i]
	if t == "" or t == "long":
		return false
	st.b[i] = ""
	st.lv[i] = 0
	pay(st, cost(st, t), 0.5)
	st.routes_dirty = true
	log_msg(st, "%s abgerissen." % bdef(t).name)
	return true


static func send_scout(st: GameState, i: int) -> bool:
	var c := scout_cost(st)
	if not valid_scout(st, i) or not afford(st, c) or st.scouts.size() >= MAX_SCOUTS:
		return false
	pay(st, c)
	st.n_scout += 1
	st.scouts.append({"i": i, "at": st.clock + 4.0 + 1.6 * Grid.cheb(i, Grid.CENTER)})
	log_msg(st, "Ein Späher bricht in den Nebel auf.")
	return true


static func offer(st: GameState, g: String) -> bool:
	var c := god_cost(st, g)
	if st.res.glaube < c:
		return false
	st.res.glaube -= c
	st.gods[g] += 1
	log_msg(st, Content.gods[g].message)
	return true


static func einherjar_gain(st: GameState) -> int:
	return floori(sqrt(st.cf / 40.0))


## Gibt die neue Welt zurück, oder null wenn Ragnarök noch nicht möglich ist.
static func ragnarok(st: GameState, new_seed: int) -> GameState:
	if st.cf < RAGNAROK:
		return null
	var gain := einherjar_gain(st)
	var ns := new_world(new_seed, st.cycle + 1, st.einherjar + gain)
	ns.lite = st.lite
	for k in ["origin", "female", "rank", "quest", "quest_end", "favor", "flags"]:
		ns.set(k, st.get(k))
	log_msg(ns, "Ragnarök! Die Welt verbrennt und steigt neu aus dem Meer. %d Einherjar kehren zurück." % gain)
	return ns
