class_name NatureModel
extends RefCounted
## Nadelbäume und Felsberge im Stil der Stilprobe. Mehrere Varianten, zwischengespeichert.

static var _cache: Dictionary = {}


static func conifer(variant: int) -> ArrayMesh:
	var key := "tree%d" % variant
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + variant
	var h := 1.0 + rng.randf_range(-0.15, 0.2)
	k.color = Color(0.32, 0.22, 0.15)
	k.tube("wood", [Vector3.ZERO, Vector3(0, h * 0.5, 0), Vector3(0, h * 0.95, 0)], [0.05, 0.035, 0.01], 6)
	var layers := 5
	for l in layers:
		var y0 := h * (0.18 + 0.15 * l)
		var r := 0.36 * (1.0 - l / float(layers + 1)) * rng.randf_range(0.9, 1.1)
		var rings := []
		for i in 4:
			var t := i / 3.0
			var row := PackedVector3Array()
			for j in 12:
				var a := TAU * j / 12.0 + l * 0.5
				var rr := r * (1.0 - t) * (0.8 + 0.25 * ((j * 7 + l * 3) % 5) / 4.0)
				var droop := 0.06 * (1.0 - t) * r / 0.36
				row.append(Vector3(cos(a) * rr, y0 + t * h * 0.28 - droop, sin(a) * rr))
			rings.append(row)
		k.color = Color(0.13, 0.24, 0.13).lerp(Color(0.24, 0.34, 0.17), rng.randf() * 0.6 + l * 0.08)
		k.loft("cloth", rings, true, Vector3.ZERO, 1.0, true)
	_cache[key] = k.commit()
	return _cache[key]


static func mountain(variant: int) -> ArrayMesh:
	var key := "mount%d" % variant
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + variant
	var segs := 14
	var bumps := []
	for j in segs:
		bumps.append(rng.randf_range(0.75, 1.2))
	var rows := 9
	var all := []
	for i in rows + 1:
		var t := i / float(rows)
		var row := PackedVector3Array()
		var cx := 0.08 * sin(t * 2.0 + variant)
		for j in segs:
			var a := TAU * j / segs
			var b: float = lerpf(bumps[j], bumps[(j + i) % segs], 0.5)
			var r := 0.58 * pow(1.0 - t, 1.25) * b + 0.01
			row.append(Vector3(cx + cos(a) * r, t * 1.0, sin(a) * r * 0.9))
		all.append(row)
	k.color = Color(0.46, 0.45, 0.42)
	k.loft("stone", all.slice(0, 7), true)
	k.color = Color(0.92, 0.93, 0.95)
	k.loft("stone", all.slice(6, rows + 1), true, Vector3.ZERO, 1.0, true)
	# Geröll am Fuß
	k.color = Color(0.5, 0.49, 0.46)
	for n in 6:
		var a := rng.randf() * TAU
		k.ellipsoid("stone", Vector3(cos(a) * 0.5, 0.03, sin(a) * 0.45), Vector3(0.07, 0.05, 0.06), 6, 4, 0.3, n)
	_cache[key] = k.commit()
	return _cache[key]
