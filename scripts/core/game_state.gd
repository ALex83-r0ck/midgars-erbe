class_name GameState
extends RefCounted
## Der komplette Spielstand. Nur Daten, keine Grafik: so lässt er sich speichern und testen.

const SAVE_VERSION := 1
const GOD_IDS := ["odin", "thor", "freyr", "freyja", "njord"]

var world_seed: int = 0
var cycle: int = 1
var einherjar: int = 0
var res: Dictionary = {"nahrung": 30.0, "holz": 50.0, "stein": 0.0, "glaube": 0.0}
var pop: float = 4.0
var b: Array[String] = []      ## Gebäudetyp je Feld, "" = leer
var lv: Array[int] = []        ## Ausbaustufe je Feld, 0 = leer
var seen: Array[bool] = []     ## Feld erkundet?
var wear: Array[float] = []    ## Trampelspuren, ab Economy.ROAD wird ein Weg daraus
var looted: Dictionary = {}    ## geplünderte Hügelgräber, Schlüssel = Feld als Text
var scouts: Array[Dictionary] = []
var n_scout: int = 0
var gods: Dictionary = {}
var cf: float = 0.0            ## Glaube in diesem Weltalter
var clock: float = 0.0         ## Spielzeit in Sekunden
var t: float = 0.0             ## Echtzeit des letzten Speicherns (Unix)
var saga: Array[String] = []
var origin: String = ""
var lite: bool = false
var female: bool = false
var rank: int = 0             ## Stufe auf dem Weg zum Jarl
var quest: int = 0            ## Nummer der aktuellen Aufgabe
var quest_end: float = -1.0   ## Spielzeit, zu der die laufende Aufgabe fertig ist, -1 = nicht begonnen
var favor: Dictionary = {}    ## Gunst je Gott (kann negativ werden: Zorn)
var flags: Array[String] = [] ## getroffene Entscheidungen, die die Geschichte sich merkt
var npc_t: float = 0.0
var warriors: int = 0
var raid: Dictionary = {}     ## laufender Raubzug: {id, n, end}
var attack: Dictionary = {}   ## angekündigter Angriff: {at, str, warned}
var next_attack: float = 0.0  ## 0 = noch nicht geplant
var attacks_seen: int = 0
var raids_won: int = 0
var rng_n: int = 0            ## Zähler für reproduzierbare Würfe

# Abgeleitet: wird beim Laden neu berechnet, nicht gespeichert.
var terrain: Array[String] = []
var poi: Dictionary = {}
var routes: Array[Dictionary] = []
var slots: Array[int] = []
var routes_dirty: bool = true
var events: Array[String] = []
var revealed: Array[int] = []
var world_dirty: bool = false   ## Gebäude haben sich ohne Spieleraktion geändert


static func fresh(seed_value: int, cycle_value: int, einherjar_value: int) -> GameState:
	var s := GameState.new()
	var n := Grid.N * Grid.N
	s.world_seed = seed_value
	s.cycle = cycle_value
	s.einherjar = einherjar_value
	for i in n:
		s.b.append("")
		s.lv.append(0)
		s.seen.append(Grid.cheb(i, Grid.CENTER) <= 3)
		s.wear.append(0.0)
	for g in GOD_IDS:
		s.gods[g] = 0
	s.b[Grid.CENTER] = "long"
	s.lv[Grid.CENTER] = 1
	s.t = Time.get_unix_time_from_system()
	s.attach_world()
	return s


## Gelände und Fundorte aus dem Startwert erzeugen.
func attach_world() -> void:
	var w := WorldGen.generate(world_seed)
	terrain = w.terrain
	poi = w.poi
	routes_dirty = true


func to_dict() -> Dictionary:
	return {
		"v": SAVE_VERSION, "seed": world_seed, "cycle": cycle, "einherjar": einherjar,
		"res": res, "pop": pop, "b": b, "lv": lv, "seen": seen, "wear": wear,
		"looted": looted, "scouts": scouts, "n_scout": n_scout, "gods": gods,
		"cf": cf, "clock": clock, "t": t, "saga": saga, "origin": origin, "lite": lite,
		"female": female, "rank": rank, "quest": quest, "quest_end": quest_end,
		"favor": favor, "flags": flags, "npc_t": npc_t,
		"warriors": warriors, "raid": raid, "attack": attack, "next_attack": next_attack,
		"attacks_seen": attacks_seen, "raids_won": raids_won, "rng_n": rng_n,
	}


## Gibt null zurück, wenn der Spielstand unbrauchbar ist.
static func from_dict(d: Dictionary) -> GameState:
	var n := Grid.N * Grid.N
	if int(d.get("v", 0)) != SAVE_VERSION:
		return null
	for key in ["b", "lv", "seen", "wear"]:
		if not (d.get(key) is Array) or (d[key] as Array).size() != n:
			return null
	var s := GameState.new()
	s.world_seed = int(d.get("seed", 0))
	s.cycle = int(d.get("cycle", 1))
	s.einherjar = int(d.get("einherjar", 0))
	for r in s.res:
		s.res[r] = float((d.get("res", {}) as Dictionary).get(r, 0.0))
	s.pop = float(d.get("pop", 4.0))
	s.b.assign((d.b as Array).map(func(v): return str(v)))
	s.lv.assign((d.lv as Array).map(func(v): return int(v)))
	s.seen.assign((d.seen as Array).map(func(v): return bool(v)))
	s.wear.assign((d.wear as Array).map(func(v): return float(v)))
	s.looted = d.get("looted", {})
	for sc in d.get("scouts", []):
		s.scouts.append({"i": int(sc.i), "at": float(sc.at)})
	s.n_scout = int(d.get("n_scout", 0))
	for g in GOD_IDS:
		s.gods[g] = int((d.get("gods", {}) as Dictionary).get(g, 0))
	s.cf = float(d.get("cf", 0.0))
	s.clock = float(d.get("clock", 0.0))
	s.t = float(d.get("t", Time.get_unix_time_from_system()))
	s.saga.assign((d.get("saga", []) as Array).map(func(v): return str(v)))
	s.origin = str(d.get("origin", ""))
	s.lite = bool(d.get("lite", false))
	s.female = bool(d.get("female", false))
	s.rank = int(d.get("rank", 0))
	s.quest = int(d.get("quest", 0))
	s.quest_end = float(d.get("quest_end", -1.0))
	for g in (d.get("favor", {}) as Dictionary):
		s.favor[g] = float(d.favor[g])
	s.flags.assign((d.get("flags", []) as Array).map(func(v): return str(v)))
	s.npc_t = float(d.get("npc_t", 0.0))
	s.warriors = int(d.get("warriors", 0))
	var rd: Dictionary = d.get("raid", {})
	if rd.has("id"):
		s.raid = {"id": str(rd.id), "n": int(rd.n), "end": float(rd.end)}
	var ad: Dictionary = d.get("attack", {})
	if ad.has("at"):
		s.attack = {"at": float(ad.at), "str": float(ad.str), "warned": bool(ad.get("warned", false))}
	s.next_attack = float(d.get("next_attack", 0.0))
	s.attacks_seen = int(d.get("attacks_seen", 0))
	s.raids_won = int(d.get("raids_won", 0))
	s.rng_n = int(d.get("rng_n", 0))
	s.attach_world()
	return s
