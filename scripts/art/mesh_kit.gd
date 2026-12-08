class_name MeshKit
extends RefCounted
## Baukasten für prozedurale Modelle. Sammelt Dreiecke je Material und baut daraus ein ArrayMesh.
## Materialnamen: wood, shingle, turf, stone, cloth, sail, skin, hair, metal.

const MAT_SHADERS := {"wood": "wood", "shingle": "shingle", "turf": "turf", "stone": "stone", "cloth": "cloth", "sail": "sail"}

static var _mat_cache: Dictionary = {}

var xf := Transform3D.IDENTITY   ## wird auf alle neuen Punkte angewendet
var color := Color.WHITE         ## Farbton für neue Punkte (Holzart, Stofffarbe …)
var _tools: Dictionary = {}


static func material(m: String) -> Material:
	if _mat_cache.has(m):
		return _mat_cache[m]
	var mat: Material
	if MAT_SHADERS.has(m):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/%s.gdshader" % MAT_SHADERS[m])
		mat = sm
	else:
		var s := StandardMaterial3D.new()
		s.vertex_color_use_as_albedo = true
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
		match m:
			"skin":
				s.roughness = 0.7
			"hair":
				s.roughness = 0.85
			"metal":
				s.metallic = 0.75
				s.roughness = 0.38
			_:
				s.roughness = 0.9
		mat = s
	_mat_cache[m] = mat
	return mat


func _st(m: String) -> SurfaceTool:
	if not _tools.has(m):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[m] = s
	return _tools[m]


## Ein Dreieck. Die Reihenfolge wird an die Normale angepasst, damit Licht und Seiten stimmen.
func tri(m: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3,
		ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
	var s := _st(m)
	var A := xf * a
	var B := xf * b
	var C := xf * c
	var bas := xf.basis
	var NA := (bas * na).normalized()
	var NB := (bas * nb).normalized()
	var NC := (bas * nc).normalized()
	# Godot: Vorderseite im Uhrzeigersinn
	if (C - A).cross(B - A).dot(NA + NB + NC) < 0.0:
		var t := B; B = C; C = t
		var tn := NB; NB = NC; NC = tn
		var tu := ub; ub = uc; uc = tu
	for v in [[A, NA, ua], [B, NB, ub], [C, NC, uc]]:
		s.set_color(color)
		s.set_normal(v[1])
		s.set_uv(v[2])
		s.add_vertex(v[0])


func quad(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, uv_scale := Vector2.ONE) -> void:
	tri(m, a, b, c, n, n, n, Vector2(0, 0), Vector2(uv_scale.x, 0), uv_scale)
	tri(m, a, c, d, n, n, n, Vector2(0, 0), uv_scale, Vector2(0, uv_scale.y))


## Quader mit Mittelpunkt, Größe und Ausrichtung. Die Holzmaserung läuft entlang der längsten Achse.
func box(m: String, center: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var h := size / 2.0
	var ax := [basis.x * h.x, basis.y * h.y, basis.z * h.z]
	for k in 3:
		for sgn: float in [-1.0, 1.0]:
			var n: Vector3 = ax[k].normalized() * sgn
			var u: Vector3 = ax[(k + 1) % 3]
			var v: Vector3 = ax[(k + 2) % 3]
			var c: Vector3 = center + ax[k] * sgn
			var su: float = size[(k + 1) % 3]
			var sv: float = size[(k + 2) % 3]
			var uvs := Vector2(su, sv) if sv >= su else Vector2(sv, su)
			quad(m, c - u - v, c + u - v, c + u + v, c - u + v, n, uvs * 4.0)


## Fläche aus Querschnitten (Ringen). closed: Ring schließt sich. hint: Richtung „außen“ bei offenen Flächen.
func loft(m: String, rings: Array, closed: bool, hint := Vector3.ZERO, v_scale := 1.0, cap := false) -> void:
	var n := rings.size()
	var k: int = (rings[0] as PackedVector3Array).size()
	var centers: Array[Vector3] = []
	for r in rings:
		var c := Vector3.ZERO
		for p in r:
			c += p
		centers.append(c / float(k))
	var normals: Array = []
	for i in n:
		var row := PackedVector3Array()
		var r: PackedVector3Array = rings[i]
		var rp: PackedVector3Array = rings[maxi(i - 1, 0)]
		var rn: PackedVector3Array = rings[mini(i + 1, n - 1)]
		for j in k:
			var jp := (j - 1 + k) % k if closed else maxi(j - 1, 0)
			var jn := (j + 1) % k if closed else mini(j + 1, k - 1)
			var t1 := r[jn] - r[jp]
			var t2 := rn[j] - rp[j]
			var nn := t1.cross(t2)
			if nn.length_squared() < 1e-12:
				nn = (r[j] - centers[i]) if closed else hint
			nn = nn.normalized()
			var out := (r[j] - centers[i]) if closed else hint
			if nn.dot(out) < 0.0:
				nn = -nn
			row.append(nn)
		normals.append(row)
	var segs := k if closed else k - 1
	for i in n - 1:
		var a: PackedVector3Array = rings[i]
		var b: PackedVector3Array = rings[i + 1]
		var na: PackedVector3Array = normals[i]
		var nb: PackedVector3Array = normals[i + 1]
		var v0 := float(i) / (n - 1) * v_scale
		var v1 := float(i + 1) / (n - 1) * v_scale
		for j in segs:
			var j2 := (j + 1) % k
			var u0 := float(j) / segs
			var u1 := float(j + 1) / segs
			tri(m, a[j], a[j2], b[j2], na[j], na[j2], nb[j2], Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1))
			tri(m, a[j], b[j2], b[j], na[j], nb[j2], nb[j], Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1))
	if cap and closed:
		for idx in [0, n - 1]:
			var r: PackedVector3Array = rings[idx]
			var c: Vector3 = centers[idx]
			var other: Vector3 = centers[1 if idx == 0 else n - 2]
			var cn := (c - other).normalized()
			for j in k:
				tri(m, c, r[j], r[(j + 1) % k], cn, cn, cn)


## Ellipse in der Ebene senkrecht zu dir, um center.
static func ring(center: Vector3, dir: Vector3, rx: float, ry: float, segs: int, side := Vector3.ZERO) -> PackedVector3Array:
	var d := dir.normalized()
	var s := side if side != Vector3.ZERO else (Vector3.UP if absf(d.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT)
	var x := d.cross(s).normalized()
	var y := x.cross(d).normalized()
	var out := PackedVector3Array()
	for j in segs:
		var a := TAU * j / segs
		out.append(center + x * cos(a) * rx + y * sin(a) * ry)
	return out


## Röhre entlang eines Pfades mit Radius je Punkt (Arme, Masten, Drachenköpfe …).
func tube(m: String, path: Array, radii: Array, segs := 8, cap := true, flat := 1.0) -> void:
	var rings := []
	var side := Vector3.ZERO
	for i in path.size():
		var a: Vector3 = path[maxi(i - 1, 0)]
		var b: Vector3 = path[mini(i + 1, path.size() - 1)]
		var d := (b - a).normalized()
		if side == Vector3.ZERO:
			side = Vector3.UP if absf(d.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
		var r: float = radii[i]
		rings.append(ring(path[i], d, r, r * flat, segs, side))
	loft(m, rings, true, Vector3.ZERO, 1.0, cap)


## Ellipsoid (Köpfe, Hände, Schildbuckel, Steine).
func ellipsoid(m: String, center: Vector3, r: Vector3, segs := 10, rows := 7, noise := 0.0, seed_value := 0) -> void:
	var rings := []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bumps := []
	for j in segs:
		bumps.append(1.0 + rng.randf_range(-noise, noise))
	for i in range(1, rows):
		var t := PI * i / rows
		var row := PackedVector3Array()
		for j in segs:
			var a := TAU * j / segs
			var bump: float = bumps[(j + i) % segs]
			row.append(center + Vector3(sin(t) * cos(a) * r.x, -cos(t) * r.y, sin(t) * sin(a) * r.z) * bump)
		rings.append(row)
	var bottom := PackedVector3Array()
	var top := PackedVector3Array()
	for j in segs:
		bottom.append(center - Vector3(0, r.y, 0))
		top.append(center + Vector3(0, r.y, 0))
	rings.push_front(bottom)
	rings.append(top)
	loft(m, rings, true)


## Runde Scheibe mit Rand (Schilde). Liegt in der Ebene senkrecht zu n.
func disc(m: String, center: Vector3, n: Vector3, radius: float, thick: float, segs := 16) -> void:
	var front := ring(center + n.normalized() * thick * 0.5, n, radius, radius, segs)
	var back := ring(center - n.normalized() * thick * 0.5, n, radius, radius, segs)
	loft(m, [back, front], true, Vector3.ZERO, 1.0, true)


func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for m in _tools:
		var s: SurfaceTool = _tools[m]
		s.generate_tangents()
		s.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(m))
	return mesh
