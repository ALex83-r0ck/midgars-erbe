class_name LongshipModel
extends RefCounted
## Langschiff: Klinkerbeplankung (überlappende Planken), hochgezogene Steven mit Drachenkopf
## und eingerolltem Schwanz, Schildreihe, Mast mit Rah und gestreiftem Segel.
## Länge 1.0 entlang z, Bug bei +z, Wasserlinie bei y = 0.

const L := 1.0
const BEAM := 0.12
const STRAKES := 7

static var _cache: Dictionary = {}


static func mesh(sail := true, enemy := false) -> ArrayMesh:
	var key := "%s%s" % [sail, enemy]
	if not _cache.has(key):
		_cache[key] = _build(sail, enemy)
	return _cache[key]


static func _b(t: float) -> float:
	return BEAM * pow(sin(PI * t), 0.55)


static func _gun(t: float) -> float:
	return 0.05 + 0.09 * pow(absf(2.0 * t - 1.0), 2.6)


static func _keel(t: float) -> float:
	return -0.055 + 0.1 * pow(absf(2.0 * t - 1.0), 3.2)


## Punkt der Bordwand: t entlang des Schiffs (0 Heck, 1 Bug), f quer (0 Kiel, 1 Reling)
static func hull_point(t: float, f: float, side: float) -> Vector3:
	var x := side * _b(t) * pow(f, 0.55)
	var y := _keel(t) + (_gun(t) - _keel(t)) * pow(f, 1.7)
	return Vector3(x, y, -L / 2 + L * t)


static func _build(sail: bool, enemy: bool) -> ArrayMesh:
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99 if enemy else 7
	var hull_col := Color(0.42, 0.29, 0.19) if not enemy else Color(0.18, 0.14, 0.12)
	var nt := 40

	# Klinkerplanken: jede Planke liegt etwas außerhalb der darunterliegenden
	for side: float in [-1.0, 1.0]:
		for s in STRAKES:
			var f0 := float(s) / STRAKES
			var f1 := float(s + 1) / STRAKES + 0.035
			var rings := []
			for i in nt + 1:
				var t := 0.005 + 0.99 * i / nt
				var out := Vector3(side, 0, 0) * (0.0025 * s)
				rings.append(PackedVector3Array([hull_point(t, f0, side) + out, hull_point(t, (f0 + f1) / 2, side) + out * 1.2, hull_point(t, minf(f1, 1.0), side) + out]))
			k.color = hull_col.lerp(Color(0.25, 0.17, 0.11), rng.randf_range(0.0, 0.35))
			k.loft("wood", rings, false, Vector3(side, -0.3, 0), 8.0)

	# Kiel und Steven als ein durchgehender Balken, an den Enden hochgezogen
	k.color = hull_col * 0.8
	var keel := []
	var kr := []
	for i in 21:
		var t := 0.005 + 0.99 * i / 20.0
		keel.append(hull_point(t, 0.0, 1.0) - Vector3(0, 0.006, 0))
		kr.append(0.008)
	k.tube("wood", keel, kr, 6)

	# Bugsteven mit Drachenkopf, Achtersteven mit eingerolltem Schwanz
	var bow: Vector3 = hull_point(0.995, 1.0, 1.0) * Vector3(0, 1, 1) - Vector3(0, 0.01, 0)
	var neck := [bow, bow + Vector3(0, 0.05, 0.03), bow + Vector3(0, 0.1, 0.045), bow + Vector3(0, 0.15, 0.04),
		bow + Vector3(0, 0.185, 0.055), bow + Vector3(0, 0.2, 0.08), bow + Vector3(0, 0.195, 0.1)]
	var nr := [0.012, 0.011, 0.01, 0.011, 0.018, 0.016, 0.008]
	k.color = hull_col if not enemy else Color(0.15, 0.12, 0.1)
	k.tube("wood", neck, nr, 8, true, 0.7)
	k.color = Color(0.62, 0.15, 0.1) if not enemy else Color(0.5, 0.5, 0.48)
	k.ellipsoid("cloth", bow + Vector3(0, 0.198, 0.07), Vector3(0.012, 0.012, 0.026), 8, 5)   # Maul
	k.color = Color(0.85, 0.7, 0.25)
	for sx: float in [-1.0, 1.0]:
		k.ellipsoid("metal", bow + Vector3(sx * 0.013, 0.205, 0.07), Vector3(0.004, 0.004, 0.004), 6, 4)  # Augen
		k.tube("wood", [bow + Vector3(sx * 0.006, 0.2, 0.055), bow + Vector3(sx * 0.014, 0.225, 0.04)], [0.004, 0.001], 4)  # Hörner
	var stern: Vector3 = hull_point(0.005, 1.0, 1.0) * Vector3(0, 1, 1) - Vector3(0, 0.01, 0)
	var tail := [stern]
	var tr := [0.012]
	for s in range(1, 13):
		var a := s / 12.0 * 1.6 * PI
		var r := 0.06 * (1.0 - s / 16.0)
		tail.append(stern + Vector3(0, 0.07 + sin(a) * r, -0.02 - (1.0 - cos(a)) * r * 0.7))
		tr.append(0.011 * (1.0 - s / 16.0))
	k.color = hull_col
	k.tube("wood", tail, tr, 7, true, 0.7)

	# Reling
	for side: float in [-1.0, 1.0]:
		var rail := []
		var rr := []
		for i in 31:
			var t := 0.06 + 0.88 * i / 30.0
			rail.append(hull_point(t, 1.0, side) + Vector3(side * 0.018, 0.004, 0))
			rr.append(0.006)
		k.color = hull_col * 0.85
		k.tube("wood", rail, rr, 5)

	# Deck aus Querplanken
	for i in 16:
		var t := 0.18 + 0.64 * i / 15.0
		var y := _gun(t) - 0.035
		k.color = Color(0.55, 0.42, 0.3).lerp(Color(0.4, 0.3, 0.2), rng.randf())
		k.box("wood", Vector3(0, y, -L / 2 + L * t), Vector3(_b(t) * 1.75, 0.006, L * 0.64 / 16 * 0.92))

	# Schildreihe
	var cols := [Color(0.78, 0.62, 0.2), Color(0.12, 0.11, 0.1), Color(0.6, 0.12, 0.08), Color(0.82, 0.78, 0.68)]
	if enemy:
		cols = [Color(0.1, 0.1, 0.1), Color(0.35, 0.33, 0.3)]
	for side: float in [-1.0, 1.0]:
		for i in 12:
			var t := 0.24 + 0.52 * i / 11.0
			var p := hull_point(t, 0.96, side) + Vector3(side * 0.028, 0.0, 0)
			k.color = cols[(i + (1 if side > 0 else 0)) % cols.size()]
			k.disc("cloth", p, Vector3(side, 0.15, 0), 0.026, 0.004, 14)
			k.color = Color(0.6, 0.6, 0.6)
			k.ellipsoid("metal", p + Vector3(side * 0.003, 0, 0), Vector3(0.006, 0.006, 0.006), 7, 4)

	# Mast, Rah, Segel, Takelage
	var mast_y := _gun(0.5) - 0.03
	k.color = Color(0.45, 0.32, 0.2)
	k.tube("wood", [Vector3(0, mast_y, 0.0), Vector3(0, 0.62, 0.0)], [0.011, 0.007], 7)
	if sail:
		var yard_y := 0.56
		k.tube("wood", [Vector3(-0.2, yard_y, 0.012), Vector3(0, yard_y + 0.004, 0.012), Vector3(0.2, yard_y, 0.012)], [0.005, 0.008, 0.005], 6)
		var rows := []
		for i in 11:
			var v := i / 10.0
			var row := PackedVector3Array()
			for j in 15:
				var u := j / 14.0
				var x := (u - 0.5) * (0.38 + 0.02 * v)
				var bulge := 0.055 * sin(PI * u) * sin(PI * (0.15 + v * 0.8))
				row.append(Vector3(x, yard_y - 0.008 - v * 0.34, 0.018 + bulge))
			rows.append(row)
		k.color = Color.WHITE
		k.loft("sail", rows, false, Vector3(0, 0, 1))
		k.color = Color(0.3, 0.25, 0.2)
		for p in [Vector3(0, 0.1, 0.48), Vector3(0, 0.1, -0.47), Vector3(0.11, 0.08, 0.02), Vector3(-0.11, 0.08, 0.02)]:
			k.tube("wood", [Vector3(0, 0.61, 0), p], [0.0018, 0.0018], 4, false)
		for sx: float in [-1.0, 1.0]:
			k.tube("wood", [Vector3(sx * 0.19, yard_y - 0.34, 0.02), Vector3(sx * 0.1, _gun(0.3) + 0.01, -0.2)], [0.0015, 0.0015], 4, false)
	else:
		# Ruder ausgefahren
		for side: float in [-1.0, 1.0]:
			for i in 8:
				var t := 0.26 + 0.48 * i / 7.0
				var p := hull_point(t, 0.9, side)
				k.color = Color(0.55, 0.42, 0.28)
				k.tube("wood", [p - Vector3(side * 0.05, -0.01, 0), p + Vector3(side * 0.22, -0.09, 0.01)], [0.0035, 0.004], 5)
	# Steuerruder an Steuerbord
	k.color = hull_col * 0.9
	k.box("wood", hull_point(0.12, 0.6, 1.0) + Vector3(0.025, -0.02, 0), Vector3(0.01, 0.09, 0.035), Basis(Vector3.RIGHT, 0.2))
	return k.commit()
