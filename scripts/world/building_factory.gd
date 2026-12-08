class_name BuildingFactory
extends RefCounted
## Erzeugt die 3D-Darstellung eines Gebäudes.
## Liegt ein echtes Modell unter res://assets/buildings/<typ>.glb (z. B. hall.glb), wird es verwendet.
## Sonst entsteht ein Platzhalter aus Grundformen.

const WOOD := Color("5b3b24")
const WOOD_DARK := Color("3a2618")
const TURF := Color("566f36")
const THATCH := Color("9c7a3c")
const STONE := Color("8d918d")
const RED := Color("8e2a22")
const GOLD := Color("d9a93c")
const BONE := Color("e8dcc4")


static func make(t: String, lvl: int, st: GameState, i: int) -> Node3D:
	var path := "res://assets/buildings/%s.glb" % t
	if ResourceLoader.exists(path):
		var scene: PackedScene = load(path)
		var n: Node3D = scene.instantiate()
		n.scale *= 1.0 + 0.12 * (lvl - 1)
		return n
	return _placeholder(t, lvl, st, i)


static func _box(p: Node3D, size: Vector3, c: Color, pos: Vector3) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _add(p, m, c, pos)


static func _prism(p: Node3D, size: Vector3, c: Color, pos: Vector3) -> MeshInstance3D:
	var m := PrismMesh.new()
	m.size = size
	return _add(p, m, c, pos)


static func _cyl(p: Node3D, top: float, bottom: float, h: float, c: Color, pos: Vector3, seg := 8) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return _add(p, m, c, pos)


static func _add(p: Node3D, mesh: Mesh, c: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = IslandView.mat(c)
	mi.position = pos
	p.add_child(mi)
	return mi


static func _hut(p: Node3D, pos: Vector3, s: float, roof := THATCH) -> void:
	_box(p, Vector3(0.32, 0.2, 0.34) * s, Color("6e4a2e"), pos + Vector3(0, 0.1 * s, 0))
	_prism(p, Vector3(0.42 * s, 0.22 * s, 0.4 * s), roof, pos + Vector3(0, 0.2 * s + 0.11 * s, 0))
	_box(p, Vector3(0.08 * s, 0.12 * s, 0.01), Color("24170e"), pos + Vector3(0, 0.06 * s, 0.17 * s + 0.006))


static func _longhouse(p: Node3D, s: float, rich: bool) -> void:
	_box(p, Vector3(0.46, 0.24, 0.78) * s, Color("6a4226") if rich else WOOD, Vector3(0, 0.12 * s, 0))
	_prism(p, Vector3(0.66, 0.34, 0.88) * s, Color("3b2a1e") if rich else TURF, Vector3(0, 0.24 * s + 0.17 * s, 0))
	for z in [-0.44 * s, 0.44 * s]:
		for sx in [-1.0, 1.0]:
			var h := _box(p, Vector3(0.035, 0.2, 0.035) * s, Color("2c1d12"), Vector3(sx * 0.05 * s, 0.6 * s, z))
			h.rotation.z = -sx * 0.55
	_box(p, Vector3(0.12 * s, 0.17 * s, 0.02), Color("24170e"), Vector3(0, 0.085 * s, 0.39 * s + 0.01))
	var cols := [RED, GOLD, BONE]
	var n := 4 if rich else 3
	for k in n:
		for sx in [-1.0, 1.0]:
			var sh := _cyl(p, 0.055 * s, 0.055 * s, 0.02, cols[(k + (1 if sx > 0 else 0)) % 3], Vector3(sx * (0.23 * s + 0.012), 0.13 * s, (k - (n - 1) / 2.0) * 0.18 * s), 12)
			sh.rotation.z = PI / 2


static func _banner(p: Node3D, pos: Vector3, h: float) -> void:
	_cyl(p, 0.012, 0.012, h, WOOD_DARK, pos + Vector3(0, h / 2, 0), 5)
	var f := _box(p, Vector3(0.01, 0.13, 0.19), RED, pos + Vector3(0, h - 0.08, 0.1))
	f.set_meta("anim", "flag")


static func _deco(p: Node3D, lvl: int) -> void:
	if lvl >= 2:
		for xz in [Vector2(0.36, 0.3), Vector2(0.3, 0.38)]:
			_cyl(p, 0.04, 0.04, 0.09, Color("7a5232"), Vector3(xz.x, 0.045, xz.y))
		for k in 5:
			_box(p, Vector3(0.02, 0.08, 0.02), Color("4a3020"), Vector3(-0.42 + k * 0.1, 0.04, 0.44))
		_box(p, Vector3(0.42, 0.015, 0.015), Color("4a3020"), Vector3(-0.22, 0.06, 0.44))
	if lvl >= 3:
		_banner(p, Vector3(0.4, 0, -0.4), 0.55)


static func _placeholder(t: String, lvl: int, st: GameState, i: int) -> Node3D:
	var g := Node3D.new()
	var r := WorldGen.Lcg.new(i * 977 + 13)
	match t:
		"long":
			_longhouse(g, 1.0 + 0.12 * (lvl - 1), lvl >= 3)
			if lvl >= 2:
				_hut(g, Vector3(0.36, 0, 0.3), 0.5)
			g.rotation.y = 0.0 if r.next() < 0.5 else PI / 2
		"hall":
			_longhouse(g, 1.15 + 0.08 * (lvl - 1), true)
			_banner(g, Vector3(0.3, 0, -0.3), 0.7)
			g.rotation.y = 0.0 if r.next() < 0.5 else PI / 2
		"hut":
			_hut(g, Vector3.ZERO, 1.1 + 0.12 * (lvl - 1), TURF if lvl >= 3 else THATCH)
			if lvl >= 2:
				_hut(g, Vector3(-0.28, 0, -0.26), 0.6)
			g.rotation.y = floorf(r.next() * 4.0) * PI / 2
		"farm":
			for k in 4:
				_box(g, Vector3(0.56, 0.05, 0.17), Color("c9a13e") if k % 2 else Color("a3822f"), Vector3(0.15, 0.025, -0.31 + k * 0.205))
			_hut(g, Vector3(-0.3, 0, -0.2), 0.62 + 0.08 * (lvl - 1), Color("8a6a2e"))
			for k in 2 + lvl:
				_cyl(g, 0.0, 0.04, 0.12, Color("e0be5a"), Vector3(-0.38 + k * 0.08, 0.06, 0.3), 5)
		"fish":
			_hut(g, Vector3(-0.15, 0, -0.12), 0.85 + 0.1 * (lvl - 1))
			var dir := Vector2(1, 0)
			for j in Grid.n4(i) + Grid.nb(i):
				if st.terrain[j] == "water":
					dir = Vector2(Grid.gx(j) - Grid.gx(i), Grid.gy(j) - Grid.gy(i)).normalized()
					break
			for bnum in (2 if lvl >= 2 else 1):
				var boat := Node3D.new()
				_box(boat, Vector3(0.12, 0.07, 0.44), Color("6b4428"), Vector3.ZERO)
				_cyl(boat, 0.01, 0.01, 0.34, WOOD_DARK, Vector3(0, 0.2, 0), 5)
				_box(boat, Vector3(0.28, 0.2, 0.012), RED, Vector3(0, 0.25, 0))
				var side := Vector2(-dir.y, dir.x) * (0.3 if bnum == 1 else 0.0)
				boat.position = Vector3(dir.x * 0.66 + side.x, -0.27, dir.y * 0.66 + side.y)
				boat.rotation.y = atan2(dir.x, dir.y) + PI / 2
				boat.set_meta("anim", "bob")
				g.add_child(boat)
		"wood":
			var logs := [Vector2(0.055, -0.06), Vector2(0.055, 0.06), Vector2(0.15, 0.0)]
			if lvl >= 2:
				logs += [Vector2(0.055, 0.18), Vector2(0.15, 0.12)]
			for l in logs:
				var log_mesh := _cyl(g, 0.055, 0.055, 0.42, Color("a87445"), Vector3(0.12, l.x, l.y), 7)
				log_mesh.rotation.z = PI / 2
			_cyl(g, 0.08, 0.09, 0.1, Color("8a5a32"), Vector3(-0.25, 0.05, -0.27))
			_hut(g, Vector3(-0.24, 0, 0.24), 0.55 + 0.08 * (lvl - 1))
		"quarry":
			_box(g, Vector3(0.5, 0.04, 0.5), Color("5d625f"), Vector3(0.08, 0.02, 0.05))
			var blocks := [Vector3(-0.05, 0.1, -0.05), Vector3(0.17, 0.1, -0.05), Vector3(0.06, 0.24, -0.05), Vector3(0.2, 0.08, 0.2), Vector3(-0.26, 0.07, 0.26)]
			for k in mini(blocks.size(), 2 + lvl):
				_box(g, Vector3(0.2, 0.15, 0.18), Color("a3a8a5") if r.next() < 0.5 else Color("8a8f8c"), blocks[k])
			_box(g, Vector3(0.03, 0.5, 0.03), WOOD_DARK, Vector3(-0.32, 0.25, -0.3))
		"temple":
			var n := 5 + 2 * lvl
			for k in n:
				var a := k / float(n) * TAU
				var s := _box(g, Vector3(0.07, 0.2 + r.next() * 0.08, 0.05), Color("7f8480"), Vector3(sin(a) * 0.35, 0.11, cos(a) * 0.35))
				s.rotation.y = a
			_box(g, Vector3(0.13, 0.38 + 0.06 * (lvl - 1), 0.05), STONE, Vector3(0, 0.19, -0.12))
			_box(g, Vector3(0.135, 0.035, 0.055), RED, Vector3(0, 0.26, -0.12))
			var fire := _cyl(g, 0.0, 0.06 + 0.01 * lvl, 0.2, Color("ff9a2e"), Vector3(0, 0.13, 0.12), 6)
			var fm := StandardMaterial3D.new()
			fm.albedo_color = Color("ff9a2e")
			fm.emission_enabled = true
			fm.emission = Color("ff7a1e")
			fm.emission_energy_multiplier = 3.0
			fire.material_override = fm
			fire.set_meta("anim", "fire")
			var light := OmniLight3D.new()
			light.light_color = Color("ffa040")
			light.light_energy = 1.2
			light.omni_range = 1.6
			light.position = Vector3(0, 0.3, 0.12)
			g.add_child(light)
		"barracks":
			_longhouse(g, 0.95 + 0.1 * (lvl - 1), false)
			for k in 2 + lvl:
				var spear := _cyl(g, 0.008, 0.008, 0.36, WOOD_DARK, Vector3(0.34, 0.18, -0.3 + k * 0.1), 4)
				spear.rotation.z = 0.15
				_cyl(g, 0.0, 0.02, 0.05, STONE, Vector3(0.36, 0.38, -0.3 + k * 0.1), 4)
			_box(g, Vector3(0.04, 0.03, 0.5), WOOD_DARK, Vector3(0.34, 0.2, -0.1))
			g.rotation.y = 0.0 if r.next() < 0.5 else PI / 2
		"harbor":
			var dir := Vector2(1, 0)
			for j in Grid.n4(i) + Grid.nb(i):
				if st.terrain[j] == "water":
					dir = Vector2(Grid.gx(j) - Grid.gx(i), Grid.gy(j) - Grid.gy(i)).normalized()
					break
			_hut(g, Vector3(-dir.x * 0.25, 0, -dir.y * 0.25), 0.8, TURF)
			var jetty := _box(g, Vector3(0.18, 0.04, 0.8), Color("6b4a2e"), Vector3(dir.x * 0.5, 0.0, dir.y * 0.5))
			jetty.rotation.y = atan2(dir.x, dir.y)
			var ship := Node3D.new()
			var hull := _box(ship, Vector3(0.16, 0.09, 0.7 + 0.08 * (lvl - 1)), Color("4e3220"), Vector3.ZERO)
			hull.rotation.x = 0.0
			_prism(ship, Vector3(0.16, 0.12, 0.08), Color("4e3220"), Vector3(0, 0.06, 0.38))
			_prism(ship, Vector3(0.16, 0.12, 0.08), Color("4e3220"), Vector3(0, 0.06, -0.38))
			_cyl(ship, 0.012, 0.012, 0.5, WOOD_DARK, Vector3(0, 0.28, 0), 5)
			_box(ship, Vector3(0.42, 0.3, 0.012), RED, Vector3(0, 0.34, 0)).rotation.y = PI / 2
			for k in 4:
				for sx in [-1.0, 1.0]:
					_cyl(ship, 0.04, 0.04, 0.01, [RED, GOLD, BONE][k % 3], Vector3(sx * 0.085, 0.04, -0.21 + k * 0.14), 8).rotation.z = PI / 2
			var side := Vector2(-dir.y, dir.x) * 0.28
			ship.position = Vector3(dir.x * 0.55 + side.x, -0.27, dir.y * 0.55 + side.y)
			ship.rotation.y = atan2(dir.x, dir.y)
			ship.set_meta("anim", "bob")
			ship.set_meta("raidship", true)
			g.add_child(ship)
		"tower":
			var h := 0.75 + 0.15 * (lvl - 1)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var leg := _cyl(g, 0.02, 0.025, h, WOOD_DARK, Vector3(sx * 0.12, h / 2, sz * 0.12), 5)
					leg.rotation = Vector3(sz * 0.06, 0, -sx * 0.06)
			_box(g, Vector3(0.36, 0.05, 0.36), Color("6b4a2e"), Vector3(0, h, 0))
			for k in 4:
				var a := k * PI / 2
				_box(g, Vector3(0.36, 0.1, 0.02), Color("5b3b24"), Vector3(sin(a) * 0.17, h + 0.07, cos(a) * 0.17)).rotation.y = a
			_prism(g, Vector3(0.44, 0.2, 0.44), TURF, Vector3(0, h + 0.3, 0))
			for k in 4:
				_cyl(g, 0.01, 0.01, 0.2, WOOD_DARK, Vector3((k % 2) * 0.36 - 0.18, h + 0.2, (k / 2) * 0.36 - 0.18), 4)
			_banner(g, Vector3(0.2, h, 0.2), 0.5)
	if t != "long" and t != "hall" and t != "temple" and t != "harbor" and t != "tower":
		_deco(g, lvl)
	for c in g.get_children():
		if c is MeshInstance3D:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return g
