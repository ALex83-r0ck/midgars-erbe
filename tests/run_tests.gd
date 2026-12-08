extends SceneTree
## Prüft die Spielregeln ohne Grafik.
## Start: godot --headless --path . -s tests/run_tests.gd

var fails := 0
var passed := 0


func check(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		fails += 1
		printerr("FEHLER: ", what)


func _init() -> void:
	Content.load_all()
	test_content()
	test_worldgen()
	test_start()
	test_yields()
	test_build_and_upgrade()
	test_roads()
	test_scouts()
	test_save_roundtrip()
	test_ragnarok()
	test_saga()
	test_npc_jarl()
	test_choice_needs_favor()
	test_war_basics()
	test_war_odds_and_save()
	test_attacks()
	print("Tests: %d bestanden, %d fehlgeschlagen" % [passed, fails])
	quit(1 if fails > 0 else 0)


func test_content() -> void:
	check(Content.buildings.size() == 11, "11 Gebäudetypen geladen")
	check(Content.gods.size() == 5, "5 Götter geladen")
	check(Content.origins.size() == 5, "5 Herkünfte geladen")


func test_worldgen() -> void:
	var a := WorldGen.generate(12345)
	var b := WorldGen.generate(12345)
	check(a.terrain == b.terrain, "gleicher Startwert ergibt gleiche Insel")
	check(a.terrain.size() == Grid.N * Grid.N, "Insel hat 225 Felder")
	check(a.terrain[Grid.CENTER] == "meadow", "Mitte ist Wiese")
	var water := (a.terrain as Array).count("water")
	check(water > 40 and water < 160, "Insel ist von Wasser umgeben (%d Wasserfelder)" % water)
	check(a.poi.size() == 6, "4 Hügelgräber und 2 Haine")
	for seed_value in [1, 99, 424242, 7777777]:
		var w := WorldGen.generate(seed_value)
		check((w.terrain as Array).count("meadow") >= 30, "genug Wiese bei Startwert %d" % seed_value)


func test_start() -> void:
	var st := Economy.new_world(2024)
	check(st.b[Grid.CENTER] == "long", "Langhaus steht in der Mitte")
	check(st.b.count("wood") == 1, "Holzfäller automatisch platziert")
	check(st.seen.count(true) == 49, "7x7 Felder sind am Anfang erkundet")
	var c := Economy.calc(st)
	check(c.cap == 5, "Langhaus gibt 5 Wohnraum")
	check(c.g.holz > 0.0, "Holz wird produziert")


func test_yields() -> void:
	var st := Economy.new_world(2024)
	var best := -1
	for i in st.b.size():
		if Economy.valid(st, i, "wood") and Economy.next_to(st, i, "forest") >= 2:
			best = i
			break
	if best < 0:
		check(false, "Wiese mit 2 Waldnachbarn gefunden")
		return
	var d := Economy.delta(st, best, "wood")
	check(d >= 0.5 - 0.001, "Holzfäller neben 2+ Wäldern bringt mindestens 0,5 Holz/s (%.2f)" % d)
	check(st.b[best] == "", "Vorschau verändert den Spielstand nicht")


func test_build_and_upgrade() -> void:
	var st := Economy.new_world(31337)
	st.res.holz = 1000.0
	st.res.stein = 1000.0
	var i := -1
	for k in st.b.size():
		if Economy.valid(st, k, "hut"):
			i = k
			break
	var holz_vorher: float = st.res.holz
	check(Economy.place(st, i, "hut"), "Hütte lässt sich bauen")
	check(st.res.holz < holz_vorher, "Bauen kostet Holz")
	check(not Economy.place(st, i, "hut"), "Feld ist danach belegt")
	check(Economy.calc(st).cap == 8, "Hütte gibt +3 Wohnraum")
	check(Economy.upgrade(st, i), "Hütte lässt sich ausbauen")
	check(Economy.calc(st).cap == 10, "Stufe 2 gibt 5 Wohnraum")
	check(Economy.upgrade(st, i) and not Economy.upgrade(st, i), "Maximal Stufe 3")
	check(Economy.demolish(st, i) and st.b[i] == "", "Abreißen räumt das Feld")
	check(not Economy.demolish(st, Grid.CENTER), "Langhaus kann nicht abgerissen werden")


func test_roads() -> void:
	var st := Economy.new_world(555)
	st.pop = 5.0
	for k in 200:
		Economy.tick(st, 1.0)
	var roads := 0
	for i in st.b.size():
		if Economy.is_road(st, i):
			roads += 1
	check(st.routes.size() > 0, "Arbeitswege werden berechnet")
	check(roads > 0, "Nach 200 s sind Trampelpfade entstanden (%d)" % roads)


func test_scouts() -> void:
	var st := Economy.new_world(888)
	st.res.nahrung = 500.0
	var target := -1
	for i in st.b.size():
		if Economy.valid_scout(st, i):
			target = i
			break
	check(Economy.send_scout(st, target), "Späher lässt sich aussenden")
	var seen_before := st.seen.count(true)
	Economy.simulate(st, 60.0)
	check(st.seen[target], "Zielfeld ist nach der Rückkehr erkundet")
	check(st.seen.count(true) > seen_before, "Späher deckt mehrere Felder auf")
	check(st.scouts.is_empty(), "Späher ist zurück")


func test_save_roundtrip() -> void:
	var st := Economy.new_world(4242)
	st.res.holz = 123.0
	Economy.simulate(st, 30.0)
	var text := JSON.stringify(st.to_dict())
	var back := GameState.from_dict(JSON.parse_string(text))
	check(back != null, "Spielstand lässt sich laden")
	check(back.b == st.b and back.lv == st.lv, "Gebäude bleiben erhalten")
	check(absf(back.res.holz - st.res.holz) < 0.01, "Ressourcen bleiben erhalten")
	check(back.terrain == st.terrain, "Insel wird gleich wiederhergestellt")
	check(GameState.from_dict({"v": 99}) == null, "Unbekanntes Format wird abgelehnt")


func test_ragnarok() -> void:
	var st := Economy.new_world(1)
	check(Economy.ragnarok(st, 2) == null, "Ragnarök erst ab 400 Glaube")
	st.cf = 1000.0
	var ns := Economy.ragnarok(st, 2)
	check(ns != null and ns.cycle == 2, "Ragnarök startet Weltalter 2")
	check(ns.einherjar == 5, "1000 Glaube ergeben 5 Einherjar")


func test_saga() -> void:
	var st := Economy.new_world(31337)
	Saga.begin(st, "fisher", false)
	check(not Saga.is_jarl(st), "Fischer ist am Anfang kein Jarl")
	check(Saga.rank_name(st) == "Fischer", "Rang heißt Fischer")
	var free := st.b.find("")
	check(not Economy.place(st, free, "hut"), "Vor dem Jarl-Titel baut die Figur nicht selbst")
	check(Saga.status(st) == "open", "Erste Aufgabe ist offen")
	check(Saga.start(st), "Erste Aufgabe beginnt")
	check(Saga.choose(st, 0) == "", "Entscheidung erst nach Ablauf der Zeit")
	Economy.simulate(st, 31.0)
	check(Saga.status(st) == "done", "Aufgabe ist nach 30 s fertig")
	check(Saga.choose(st, 0) != "", "Entscheidung wird angenommen")
	check(st.favor.njord == 10.0, "Njörds Gunst steigt")
	# Die übrigen Aufgaben durchspielen, Vorräte auffüllen, damit nichts blockiert
	var guard := 0
	while not Saga.is_jarl(st) and guard < 10:
		guard += 1
		for r in Economy.RES:
			st.res[r] = 500.0
		check(Saga.start(st), "Aufgabe %d beginnt" % st.quest)
		Economy.simulate(st, 100.0)
		var idx := 2 if st.quest == 2 else 0     # Njörds ruhige See braucht Gunst 8: vorhanden
		check(Saga.choose(st, idx) != "", "Entscheidung in Aufgabe %d" % st.quest)
	check(Saga.is_jarl(st) and Saga.rank_name(st) == "Jarl", "Nach vier Aufgaben ist man Jarl")
	check(Saga.status(st) == "none", "Keine Aufgabe mehr offen")
	check(Economy.place(st, Economy.best_tile(st, "hut"), "hut"), "Als Jarl baut man selbst")
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(st.to_dict())))
	check(back.rank == st.rank and back.origin == "fisher" and back.flags == st.flags, "Saga-Fortschritt wird gespeichert")
	var ns := Economy.ragnarok(back, 5) if back.cf >= Economy.RAGNAROK else null
	if ns == null:
		back.cf = 500.0
		ns = Economy.ragnarok(back, 5)
	check(ns.origin == "fisher" and Saga.is_jarl(ns), "Nach Ragnarök bleibt man Jarl")


func test_npc_jarl() -> void:
	var st := Economy.new_world(2024)
	Saga.begin(st, "fisher", true)
	check(Saga.rank_name(st) == "Fischerin", "Weibliche Rangnamen")
	var before := st.b.filter(func(t): return t != "").size()
	st.res.holz = 300.0
	st.res.nahrung = 300.0
	Economy.simulate(st, 26.0 * 4)
	var after := st.b.filter(func(t): return t != "").size()
	check(after > before, "Der alte Jarl baut von selbst (%d -> %d)" % [before, after])
	for r in Economy.RES:
		st.res[r] = 2000.0
	Economy.simulate(st, 25.0 * 16)
	var huts := Economy.count(st, "hut")
	var total := st.b.filter(func(t): return t != "").size()
	check(huts * 2 <= total, "Der alte Jarl baut nicht nur Hütten (%d von %d)" % [huts, total])
	check(Economy.count(st, "quarry") >= 1, "Der alte Jarl baut einen Steinbruch")
	var c := Economy.calc(st)
	check(st.pop - c.need < 6.0, "Kaum Leute ohne Arbeit (%.1f)" % (st.pop - c.need))
	var st2 := Economy.new_world(2024)
	st2.res.holz = 300.0
	Economy.simulate(st2, 26.0 * 4)
	check(st2.b.filter(func(t): return t != "").size() == before, "Ohne Herkunft baut niemand automatisch")


func test_choice_needs_favor() -> void:
	var st := Economy.new_world(77)
	Saga.begin(st, "fisher", false)
	st.quest = 2
	st.res.holz = 100.0
	check(Saga.start(st), "Heringszug beginnt")
	Economy.simulate(st, 91.0)
	check(Saga.choose(st, 2) == "", "Ohne Gunst hilft Njörd nicht")
	check(Saga.choose(st, 1) != "", "Abwarten geht immer")


## Hilfsfunktion: Fischer-Jarl mit Vorräten, ohne die Saga durchzuspielen.
func _jarl_world(seed_value: int) -> GameState:
	var st := Economy.new_world(seed_value)
	Saga.begin(st, "fisher", false)
	st.rank = 3
	st.quest = 4
	for r in Economy.RES:
		st.res[r] = 1000.0
	st.pop = 12.0
	return st


func test_war_basics() -> void:
	var st := Economy.new_world(55)
	Saga.begin(st, "fisher", false)
	st.res.holz = 500.0
	check(not War.recruit(st, 1), "Vor dem Jarl-Titel keine Krieger")
	st = _jarl_world(55)
	check(not War.recruit(st, 1), "Ohne Kriegerhalle keine Krieger")
	check(Economy.place(st, Economy.best_tile(st, "barracks"), "barracks"), "Kriegerhalle baubar")
	check(War.cap(st) == 5, "Kriegerhalle fasst 5")
	check(War.recruit(st, 3), "Drei Krieger ausgebildet")
	check(st.warriors == 3 and st.pop == 9.0, "Krieger kommen aus der Bevölkerung")
	check(not War.recruit(st, 3), "Nicht mehr als die Halle fasst")
	check(Economy.calc(st).rate.nahrung < Economy.calc(st).g.nahrung - 0.1 * st.pop - 0.29, "Krieger essen mit")
	check(not War.send_raid(st, "skarvik", 3), "Ohne Bootshaus kein Raubzug")
	var h := Economy.best_tile(st, "harbor")
	check(h >= 0 and Economy.next_to(st, h, "water") > 0, "Bootshaus steht am Wasser")
	check(Economy.place(st, h, "harbor"), "Bootshaus baubar")
	check(War.send_raid(st, "skarvik", 3), "Raubzug legt ab")
	check(War.home(st) == 0, "Die Krieger sind unterwegs")
	check(not War.send_raid(st, "draugr", 1), "Nur ein Raubzug gleichzeitig")
	check(absf(War.raid_time(st, "skarvik") - 144.0) < 0.01, "Fischer-Jarl segelt 20 % schneller")
	Economy.simulate(st, 150.0)
	check(st.raid.is_empty(), "Raubzug ist zurück")
	check(st.warriors >= 1, "Mindestens ein Krieger kommt heim")
	check(st.saga.any(func(m): return "Skarvik" in m), "Bericht über den Raubzug im Saga-Log")


func test_war_odds_and_save() -> void:
	check(War.odds(10.0, 10.0) == 0.5, "Gleich stark: halbe Chance")
	check(War.odds(20.0, 10.0) == 0.8, "Doppelt so stark: 80 %")
	check(War.odds(0.0, 5.0) == 0.0, "Ohne Krieger keine Chance")
	var st := _jarl_world(56)
	Economy.place(st, Economy.best_tile(st, "barracks"), "barracks")
	Economy.place(st, Economy.best_tile(st, "harbor"), "harbor")
	War.recruit(st, 4)
	War.send_raid(st, "draugr", 2)
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(st.to_dict())))
	check(back.warriors == 4 and back.raid.id == "draugr" and back.raid.n == 2, "Krieger und Raubzug werden gespeichert")
	# Gleicher Spielstand -> gleicher Ausgang (keine Neuladen-Tricks)
	var a := GameState.from_dict(JSON.parse_string(JSON.stringify(st.to_dict())))
	var b := GameState.from_dict(JSON.parse_string(JSON.stringify(st.to_dict())))
	Economy.simulate(a, 400.0)
	Economy.simulate(b, 400.0)
	check(a.warriors == b.warriors and a.res.stein == b.res.stein, "Ausgang ist reproduzierbar")


func test_attacks() -> void:
	var st := _jarl_world(57)
	Economy.simulate(st, 1.0)
	check(st.next_attack > 800.0, "Erster Angriff frühestens nach 15 Minuten")
	Economy.simulate(st, War.FIRST_ATTACK - 30.0)
	check(not st.attack.is_empty() and st.attack.warned, "Angriff wird vorher angekündigt")
	var buildings := st.b.duplicate()
	Economy.simulate(st, 40.0)
	check(st.attack.is_empty() and st.attacks_seen == 1, "Angriff ist vorbei")
	check(st.b == buildings, "Angriffe zerstören keine Gebäude")
	check(st.next_attack > st.clock + 800.0, "Nächster Angriff erst nach einer Pause")
	check(War.attack_strength(st) > 3.0, "Angriffe werden stärker")
	var npc := Economy.new_world(58)
	Saga.begin(npc, "fisher", false)
	Economy.simulate(npc, 2000.0)
	check(npc.attacks_seen == 0, "Solange der alte Jarl herrscht, greift niemand an")
