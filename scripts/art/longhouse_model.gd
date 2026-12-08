class_name LonghouseModel
extends RefCounted
## Langhaus nach dem Vorbild von Trelleborg und Fyrkat: bauchige Längswände aus Stabbrettern,
## schräge Außenstützen, durchhängender First, gekreuzte Giebelbretter mit Drachenköpfen.
## Maße in Feldern: Länge ~0.92, Breite ~0.5. Stufe 1: Grassodendach, ab Stufe 2 Schindeln, „rich“: Schnitzwerk und Gold.

const L := 0.92
const W_MID := 0.50
const W_END := 0.38
const WALL_H := 0.16
const RIDGE := 0.44
const HOG := 0.05
const OVER := 0.05

static var _cache: Dictionary = {}


static func mesh(lvl: int, rich: bool) -> ArrayMesh:
	var key := "%d%s" % [lvl, rich]
	if not _cache.has(key):
		_cache[key] = _build(lvl, rich)
	return _cache[key]


static func half_w(z: float) -> float:
	var t := 2.0 * z / L
	return (W_END + (W_MID - W_END) * (1.0 - t * t)) / 2.0


static func ridge_y(z: float) -> float:
	var t := 2.0 * z / L
	return RIDGE - HOG * t * t


static func zc_of(z: float) -> float:
	return clampf(z, -L / 2, L / 2)


static func roof_y(z: float, u: float) -> float:
	## u = -1 (linke Traufe) … 0 (First) … 1 (rechte Traufe)
	return WALL_H + (ridge_y(z) - WALL_H) * (1.0 - pow(absf(u), 1.15))


static func _build(lvl: int, rich: bool) -> ArrayMesh:
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711 + lvl
	var oak := Color(0.48, 0.38, 0.29)
	var dark := Color(0.3, 0.23, 0.17)

	# Steinsockel
	k.color = Color(0.55, 0.55, 0.52)
	for side: float in [-1.0, 1.0]:
		var n := 22
		for i in n:
			var z := -L / 2 + L * (i + 0.5) / n
			k.ellipsoid("stone", Vector3(side * (half_w(z) + 0.004), 0.006, z), Vector3(0.022, 0.016, 0.026), 6, 4, 0.25, i * 7 + int(side))

	# Bauchige Längswände aus senkrechten Stabbrettern
	for side: float in [-1.0, 1.0]:
		var n := 30
		for i in n:
			var z0 := -L / 2 + L * i / n
			var z1 := -L / 2 + L * (i + 1) / n
			var p0 := Vector3(side * half_w(z0), 0, z0)
			var p1 := Vector3(side * half_w(z1), 0, z1)
			var mid := (p0 + p1) / 2.0
			var along := (p1 - p0)
			var h := WALL_H + 0.01 + rng.randf_range(-0.004, 0.004)
			k.color = oak.lerp(dark, rng.randf_range(0.0, 0.45))
			var bas := Basis(along.normalized(), Vector3.UP, along.normalized().cross(Vector3.UP))
			k.box("wood", mid + Vector3(0, h / 2, 0), Vector3(along.length() * 0.96, h, 0.012), bas)
		# Schwelle und Wandrähm
		k.color = dark
		var sill := []
		var plate := []
		var radii := []
		for i in 25:
			var z := -L / 2 + L * i / 24.0
			sill.append(Vector3(side * (half_w(z) + 0.004), 0.012, z))
			plate.append(Vector3(side * (half_w(z) + 0.002), WALL_H + 0.008, z))
			radii.append(0.009)
		k.tube("wood", sill, radii, 5, true)
		k.tube("wood", plate, radii, 5, true)
		# Schräge Außenstützen (typisch für Trelleborg-Häuser)
		for i in 9:
			var z := -L / 2 + L * (i + 0.5) / 9.0
			var top := Vector3(side * half_w(z), WALL_H, z)
			var foot := Vector3(side * (half_w(z) + 0.075), 0.0, z)
			k.color = dark.lerp(oak, rng.randf_range(0.0, 0.3))
			k.tube("wood", [foot, foot.lerp(top, 0.5) + Vector3(side * 0.004, 0, 0), top], [0.010, 0.009, 0.008], 6)

	# Giebelwände aus waagerechten Bohlen, mit Tür vorn
	for zs: float in [-1.0, 1.0]:
		var z := zs * L / 2
		var hw := half_w(z)
		# senkrechte Stabbretter, oben dem Dach folgend
		var cols := 18
		for c in cols:
			var x0 := -hw + 2.0 * hw * c / cols
			var x1 := -hw + 2.0 * hw * (c + 1) / cols
			var xm := (x0 + x1) / 2.0
			var h := roof_y(zc_of(z), xm / hw) - 0.01
			k.color = oak.lerp(dark, rng.randf_range(0.0, 0.5))
			k.box("wood", Vector3(xm, h / 2.0, z), Vector3((x1 - x0) * 0.94, h, 0.012))
		if zs > 0:
			k.color = Color(0.14, 0.09, 0.06)
			k.box("wood", Vector3(0, 0.07, z + 0.008), Vector3(0.08, 0.14, 0.006))
			k.color = dark
			for sx: float in [-1.0, 1.0]:
				k.box("wood", Vector3(sx * 0.047, 0.075, z + 0.012), Vector3(0.014, 0.15, 0.014))
			k.box("wood", Vector3(0, 0.154, z + 0.012), Vector3(0.11, 0.016, 0.016))
			if rich:
				k.color = Color(0.75, 0.55, 0.18)
				k.ellipsoid("metal", Vector3(0.02, 0.07, z + 0.013), Vector3(0.006, 0.006, 0.003), 6, 4)

	# Dach: Ober- und Unterseite, Traufkanten
	var roof_mat := "turf" if lvl <= 1 else "shingle"
	var nz := 26
	var nu := 13
	var top_rings := []
	var bottom_rings := []
	for i in nz + 1:
		var z := -L / 2 - OVER + (L + 2.0 * OVER) * i / nz
		var zc := clampf(z, -L / 2, L / 2)
		var top := PackedVector3Array()
		var bot := PackedVector3Array()
		for j in nu + 1:
			var u := -1.0 + 2.0 * j / nu
			var x := u * (half_w(zc) + OVER)
			var y := roof_y(zc, u) - absf(u) * 0.03
			var bump := 0.0
			if roof_mat == "turf":
				bump = 0.008 * sin(z * 37.0 + u * 11.0) * sin(u * 23.0)
			top.append(Vector3(x, y + 0.03 + bump, z))
			bot.append(Vector3(x, y, z))
		top_rings.append(top)
		bottom_rings.append(bot)
	k.color = Color.WHITE
	k.loft(roof_mat, top_rings, false, Vector3.UP)
	k.color = Color(0.5, 0.42, 0.34)
	k.loft("wood", bottom_rings, false, Vector3.DOWN, 6.0)
	# Kanten schließen (Traufe und Giebelüberstand)
	for j: int in [0, nu]:
		var a := []
		for i in nz + 1:
			a.append(PackedVector3Array([bottom_rings[i][j], top_rings[i][j]]))
		k.loft(roof_mat, a, false, Vector3(-1 if j == 0 else 1, 0, 0))
	for i: int in [0, nz]:
		var a := []
		for j in nu + 1:
			a.append(PackedVector3Array([bottom_rings[i][j], top_rings[i][j]]))
		k.loft(roof_mat, a, false, Vector3(0, 0, -1 if i == 0 else 1))

	# Firstbalken
	k.color = dark
	var ridge_path := []
	var rr := []
	for i in 21:
		var z := -L / 2 - OVER + (L + 2 * OVER) * i / 20.0
		ridge_path.append(Vector3(0, ridge_y(clampf(z, -L / 2, L / 2)) + 0.035, z))
		rr.append(0.012)
	k.tube("wood", ridge_path, rr, 6)

	# Gekreuzte Giebelbretter, die in Drachenköpfen enden
	for zs: float in [-1.0, 1.0]:
		var z := zs * (L / 2 + OVER + 0.004)
		var zc := zs * L / 2
		for sx: float in [-1.0, 1.0]:
			var path := []
			var radii := []
			for s in 8:
				var u := sx * (1.0 - s / 7.0)
				path.append(Vector3(u * (half_w(zc) + OVER), roof_y(zc, u) + 0.036 - absf(u) * 0.03, z))
				radii.append(0.008)
			# über den First hinaus, nach außen geschwungen
			var tip: Vector3 = path[path.size() - 1]
			for s in range(1, 6):
				var t := s / 5.0
				path.append(tip + Vector3(-sx * 0.05 * t, 0.07 * t - 0.012 * t * t, zs * 0.03 * t * t))
				radii.append(0.008 + (0.007 * sin(t * PI) if rich else 0.0))
			k.color = Color(0.30, 0.20, 0.13) if not rich else Color(0.45, 0.16, 0.10)
			k.tube("wood", path, radii, 6, true, 0.5)
			if rich:
				var head: Vector3 = path[path.size() - 1]
				k.color = Color(0.78, 0.58, 0.2)
				k.ellipsoid("metal", head + Vector3(-sx * 0.012, 0.004, 0), Vector3(0.016, 0.01, 0.009), 7, 5)

	# Rauchloch mit Abdeckung
	k.color = Color(0.1, 0.08, 0.06)
	k.box("wood", Vector3(0, ridge_y(0.1) + 0.04, 0.1), Vector3(0.05, 0.014, 0.07))

	# Ausbau: Anbau mit Holzstapel und Bank
	if lvl >= 2:
		k.color = Color(0.58, 0.42, 0.28)
		for i in 6:
			var y := 0.012 + (i / 3) * 0.022
			var x := 0.25 + (i % 3) * 0.024 + (0.012 if i >= 3 else 0.0)
			k.tube("wood", [Vector3(x, y, 0.12), Vector3(x, y, 0.26)], [0.011, 0.011], 7)
		k.color = dark
		k.box("wood", Vector3(-0.27, 0.035, 0.1), Vector3(0.03, 0.012, 0.16))
	return k.commit()
