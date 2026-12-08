class_name IslandView
extends Node3D
## Zeichnet die Insel: Gelände, Bäume, Berge, Meer, Nebel, Wege, Gebäude und Bewohner.
## Alles hier sind Platzhalter aus Grundformen. Echte Modelle kommen über BuildingFactory.

const H := {"water": -0.35, "meadow": 0.0, "forest": 0.02, "mount": 0.08}
const TC := {"water": Color("2d4f5c"), "meadow": Color("5f7a3a"), "forest": Color("3f5a2c"), "mount": Color("6c6f6a")}

static var _mats: Dictionary = {}

var st: GameState
var _ground: Node3D
var _deco: Node3D
var _fog: Node3D
var _roads: Node3D
var _buildings: Node3D
var _people: Node3D
var _marks: Node3D
var _fog_nodes: Dictionary = {}      ## Feld -> Nebelknoten
var _tile_deco: Dictionary = {}      ## Feld -> Bäume, Berge usw. (unter Nebel verborgen)
var _bnodes: Dictionary = {}         ## Feld -> {key, node}
var _road_nodes: Dictionary = {}
var _walkers: Array[Dictionary] = []
var _time := 0.0
var _select: MeshInstance3D
var _enemy: Array[Node3D] = []
var _enemy_from := Vector3.ZERO
var _enemy_to := Vector3.ZERO


## Gemeinsame, zwischengespeicherte Materialien je Farbe (spart Draw-Calls auf dem Handy).
static func mat(c: Color, alpha := 1.0) -> StandardMaterial3D:
	var key := c.to_html() + str(alpha)
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(c, alpha)
		m.roughness = 0.9
		if alpha < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats[key] = m
	return _mats[key]


func _ready() -> void:
	for n in ["_ground", "_deco", "_roads", "_buildings", "_people", "_marks", "_fog"]:
		var node := Node3D.new()
		node.name = n.trim_prefix("_")
		add_child(node)
		set(n, node)
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	sea.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("1f3a47")
	sm.roughness = 0.25
	sm.metallic = 0.2
	sea.material_override = sm
	sea.position.y = -0.3
	add_child(sea)
	_select = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.5
	_select.mesh = tm
	var selm := StandardMaterial3D.new()
	selm.albedo_color = Color("f0c860")
	selm.emission_enabled = true
	selm.emission = Color("f0c860")
	selm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_select.material_override = selm
	_select.visible = false
	add_child(_select)


## Baut die ganze Insel neu auf (neue Welt oder Spielstand geladen).
func rebuild(state: GameState) -> void:
	st = state
	for layer in [_ground, _deco, _fog, _roads, _buildings, _marks]:
		for c in layer.get_children():
			c.queue_free()
	_fog_nodes.clear()
	_tile_deco.clear()
	_bnodes.clear()
	_road_nodes.clear()
	var r := WorldGen.Lcg.new(st.world_seed)
	for i in st.terrain.size():
		var t := st.terrain[i]
		var p := Grid.world_pos(i)
		if t != "water":
			var tile := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(1.0, 0.5, 1.0)
			tile.mesh = bm
			var c: Color = TC[t]
			tile.material_override = mat(c.lerp(Color.BLACK, r.next() * 0.08))
			tile.position = p + Vector3(0, H[t] - 0.25, 0)
			_ground.add_child(tile)
		_decorate(i, t, p, r)
		if not st.seen[i]:
			var f := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.85
			sp.height = 0.45
			sp.radial_segments = 12
			sp.rings = 6
			f.mesh = sp
			f.material_override = _fog_mat()
			f.position = p + Vector3(0, 0.12 + r.next() * 0.08, 0)
			f.rotation.y = r.next() * TAU
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_fog.add_child(f)
			_fog_nodes[i] = f
	sync()


func _decorate(i: int, t: String, p: Vector3, r: WorldGen.Lcg) -> void:
	var holder := Node3D.new()
	holder.visible = st.seen[i]
	_deco.add_child(holder)
	_tile_deco[i] = holder
	match t:
		"forest":
			for k in 3 + floori(r.next() * 3):
				var tree := Node3D.new()
				var h := 0.35 + r.next() * 0.25
				var trunk := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.03
				cm.bottom_radius = 0.04
				cm.height = 0.12
				cm.radial_segments = 5
				trunk.mesh = cm
				trunk.material_override = mat(Color("3a2618"))
				trunk.position.y = 0.06
				tree.add_child(trunk)
				var crown := MeshInstance3D.new()
				var cn := CylinderMesh.new()
				cn.top_radius = 0.0
				cn.bottom_radius = 0.14 + r.next() * 0.05
				cn.height = h
				cn.radial_segments = 6
				crown.mesh = cn
				crown.material_override = mat(Color("24401f").lerp(Color("3d5e2a"), r.next()))
				crown.position.y = 0.1 + h / 2
				tree.add_child(crown)
				tree.position = p + Vector3(r.next() * 0.7 - 0.35, H.forest, r.next() * 0.7 - 0.35)
				holder.add_child(tree)
		"mount":
			var m := MeshInstance3D.new()
			var cn := CylinderMesh.new()
			cn.top_radius = 0.02
			cn.bottom_radius = 0.55
			cn.height = 0.7 + r.next() * 0.5
			cn.radial_segments = 7
			m.mesh = cn
			m.material_override = mat(Color("70746f").lerp(Color("595c58"), r.next()))
			m.position = p + Vector3(0, H.mount + cn.height / 2, 0)
			m.rotation.y = r.next() * TAU
			holder.add_child(m)
			var cap := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = 0.0
			cc.bottom_radius = 0.16
			cc.height = 0.2
			cc.radial_segments = 7
			cap.mesh = cc
			cap.material_override = mat(Color("e6eaec"))
			cap.position = p + Vector3(0, H.mount + cn.height - 0.08, 0)
			holder.add_child(cap)
	var kind: String = st.poi.get(i, "")
	if kind == "barrow":
		var mound := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.32
		sp.height = 0.3
		mound.mesh = sp
		mound.material_override = mat(Color("4d6a33"))
		mound.position = p + Vector3(0, 0.02, 0)
		holder.add_child(mound)
		var stone := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.08, 0.3, 0.05)
		stone.mesh = bm
		stone.material_override = mat(Color("8d918d"))
		stone.position = p + Vector3(0.25, 0.15, 0.2)
		holder.add_child(stone)
	elif kind == "grove":
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.33
		tm.outer_radius = 0.38
		ring.mesh = tm
		ring.material_override = mat(Color("c8b46a"))
		ring.position = p + Vector3(0, 0.03, 0)
		holder.add_child(ring)


## Gleicht Gebäude, Wege und Bewohner mit dem Spielstand ab, ohne alles neu zu bauen.
func sync() -> void:
	if st == null:
		return
	for i in st.b.size():
		var key := "%s%d" % [st.b[i], st.lv[i]]
		var cur: Dictionary = _bnodes.get(i, {})
		if cur.get("key", "") == key:
			continue
		if cur.has("node"):
			cur.node.queue_free()
		_bnodes.erase(i)
		if st.b[i] != "":
			var n := BuildingFactory.make(st.b[i], st.lv[i], st, i)
			n.position = Grid.world_pos(i) + Vector3(0, H[st.terrain[i]], 0)
			_buildings.add_child(n)
			_bnodes[i] = {"key": key, "node": n}
	_sync_roads()
	_sync_people()


func _sync_roads() -> void:
	for i in st.wear.size():
		var w: float = st.wear[i]
		var show := w >= 8.0 and st.b[i] == "" and st.terrain[i] != "water"
		var n: MeshInstance3D = _road_nodes.get(i)
		if not show:
			if n:
				n.queue_free()
				_road_nodes.erase(i)
			continue
		if n == null:
			n = MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(0.5, 0.5)
			n.mesh = pm
			n.position = Grid.world_pos(i) + Vector3(0, H[st.terrain[i]] + 0.005, 0)
			_roads.add_child(n)
			_road_nodes[i] = n
		var road := w >= Economy.ROAD
		n.material_override = mat(Color("8a7350") if road else Color("6e6440"), 1.0 if road else clampf(w / Economy.ROAD, 0.2, 0.8))
		var s := 1.0 if road else 0.7
		n.scale = Vector3(s, 1, s)


func _sync_people() -> void:
	var want := mini(roundi(st.pop), 24)
	var routes := st.routes.filter(func(rt): return rt.p.size() > 1)
	while _walkers.size() > want:
		_walkers.pop_back().node.queue_free()
	var r := WorldGen.Lcg.new(_walkers.size() + 7)
	while _walkers.size() < want:
		var k := _walkers.size()
		var node := Node3D.new()
		var kind := k % 3        # 0 Mann, 1 Frau, 2 Kind
		var s := 0.7 if kind == 2 else 1.0
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.035 * s
		cap.height = 0.14 * s
		body.mesh = cap
		body.material_override = mat([Color("6b4a2e"), Color("7a2e2a"), Color("5c6b45")][kind])
		body.position.y = 0.07 * s
		node.add_child(body)
		var head := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = 0.025 * s
		hs.height = 0.05 * s
		head.mesh = hs
		head.material_override = mat(Color("d8b48c"))
		head.position.y = 0.16 * s
		node.add_child(head)
		_people.add_child(node)
		_walkers.append({"node": node, "route": -1, "t": r.next(), "speed": 0.25 + r.next() * 0.15})
	for k in _walkers.size():
		var wk: Dictionary = _walkers[k]
		if routes.is_empty():
			wk.route = -1
		elif wk.route < 0 or wk.route >= routes.size():
			wk.route = k % routes.size()
		wk.path = routes[wk.route].p if wk.route >= 0 else [Grid.CENTER]


func reveal(tiles: Array) -> void:
	for i in tiles:
		var f: Node3D = _fog_nodes.get(i)
		if f == null:
			continue
		_fog_nodes.erase(i)
		if _tile_deco.has(i):
			_tile_deco[i].visible = true
		var tw := create_tween().set_parallel()
		tw.tween_property(f, "position:y", f.position.y + 1.2, 1.2)
		tw.tween_property(f, "scale", Vector3(1.6, 0.2, 1.6), 1.2)
		tw.chain().tween_callback(f.queue_free)


static var _fogm: StandardMaterial3D

static func _fog_mat() -> StandardMaterial3D:
	if _fogm == null:
		_fogm = StandardMaterial3D.new()
		_fogm.albedo_color = Color(0.55, 0.6, 0.64, 0.82)
		_fogm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_fogm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _fogm


func select(i: int) -> void:
	_select.visible = i >= 0
	if i >= 0:
		_select.position = Grid.world_pos(i) + Vector3(0, H[st.terrain[i]] + 0.03, 0)


func _process(delta: float) -> void:
	_time += delta
	_select.rotation.y += delta * 0.8
	for e in _bnodes.values():
		_animate(e.node)
	_update_enemies()
	for wk in _walkers:
		var path: Array = wk.get("path", [Grid.CENTER])
		var n := path.size()
		if n < 2:
			wk.node.position = Grid.world_pos(path[0]) + Vector3(sin(_time + wk.t * 9.0) * 0.3, 0, cos(_time * 0.7 + wk.t * 5.0) * 0.3)
			continue
		# Hin und zurück entlang des Pfades (Arbeit <-> Zuhause)
		wk.t = fmod(wk.t + delta * wk.speed / (n - 1), 2.0)
		var u: float = wk.t if wk.t <= 1.0 else 2.0 - wk.t
		var f := u * (n - 1)
		var a := mini(floori(f), n - 2)
		var pa := Grid.world_pos(path[a])
		var pb := Grid.world_pos(path[a + 1])
		var pos := pa.lerp(pb, f - a)
		var side := Vector3(pb.z - pa.z, 0, pa.x - pb.x) * 0.12 * (1.0 if wk.t <= 1.0 else -1.0)
		var prev: Vector3 = wk.node.position
		wk.node.position = pos + side + Vector3(0, absf(sin(_time * 12.0 + wk.t)) * 0.015, 0)
		var d: Vector3 = wk.node.position - prev
		if d.length_squared() > 1e-6:
			wk.node.rotation.y = atan2(d.x, d.z)


## Feindliche Langschiffe: erscheinen bei der Vorwarnung am Horizont und laufen auf den Fjord zu.
func _update_enemies() -> void:
	var show := st != null and War.warned(st)
	if not show:
		for e in _enemy:
			e.queue_free()
		_enemy.clear()
		return
	if _enemy.is_empty():
		var best := -1
		for i in st.terrain.size():
			if st.terrain[i] == "water" and (best < 0 or Grid.cheb(i, Grid.CENTER) < Grid.cheb(best, Grid.CENTER)):
				best = i
		_enemy_to = Grid.world_pos(best) if best >= 0 else Vector3(0, 0, 7)
		_enemy_from = _enemy_to.normalized() * 22.0
		for k in 3:
			var ship := Node3D.new()
			var hull := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.22, 0.12, 0.95)
			hull.mesh = bm
			hull.material_override = mat(Color("2a1d14"))
			ship.add_child(hull)
			var sail := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.55, 0.4, 0.015)
			sail.mesh = sm
			sail.material_override = mat(Color("161616"))
			sail.position.y = 0.4
			ship.add_child(sail)
			var mast := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.015
			cm.bottom_radius = 0.015
			cm.height = 0.6
			mast.mesh = cm
			mast.material_override = mat(Color("3a2618"))
			mast.position.y = 0.3
			ship.add_child(mast)
			ship.rotation.y = atan2(_enemy_to.x - _enemy_from.x, _enemy_to.z - _enemy_from.z)
			add_child(ship)
			_enemy.append(ship)
	var u := clampf(1.0 - (float(st.attack.at) - st.clock) / War.warn_time(st), 0.0, 1.0)
	var side := Vector3(_enemy_to.z - _enemy_from.z, 0, _enemy_from.x - _enemy_to.x).normalized()
	for k in _enemy.size():
		var off := side * (k - 1) * 0.7 - (_enemy_to - _enemy_from).normalized() * absf(k - 1) * 0.6
		_enemy[k].position = _enemy_from.lerp(_enemy_to, u) + off + Vector3(0, -0.27 + sin(_time * 1.3 + k) * 0.03, 0)


func _animate(n: Node) -> void:
	for c in n.get_children():
		if c.has_meta("raidship"):
			c.visible = st.raid.is_empty()
		if not c.has_meta("anim"):
			continue
		match c.get_meta("anim"):
			"flag": c.rotation.y = sin(_time * 3.0 + c.position.x * 5.0) * 0.25
			"bob":
				c.position.y = -0.27 + sin(_time * 1.5 + c.position.x * 3.0) * 0.02
				c.rotation.z = sin(_time * 1.2) * 0.05
			"fire": c.scale = Vector3.ONE * (0.85 + sin(_time * 11.0) * 0.08 + sin(_time * 17.0) * 0.07)
