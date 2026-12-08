extends Node3D
## Hauptszene: Licht und Himmel, Kamera, Insel und Oberfläche verbinden.
## Start mit "-- --screenshot=pfad.png" macht nach kurzer Zeit ein Bild und beendet das Spiel (für Tests).

var view: IslandView
var rig: CameraRig
var hud: Hud
var _hints: Node3D
var _shot_path := ""
var _shot_time := 0.0


func _ready() -> void:
	_setup_environment()
	view = IslandView.new()
	add_child(view)
	_hints = Node3D.new()
	add_child(_hints)
	rig = CameraRig.new()
	add_child(rig)
	hud = Hud.new()
	add_child(hud)

	rig.tapped.connect(_on_tap)
	hud.mode_changed.connect(_on_mode)
	Game.world_changed.connect(_on_world_changed)
	Game.tiles_revealed.connect(view.reveal)
	view.rebuild(Game.st)
	_last_seed = Game.st.world_seed
	for m in Game.st.saga.slice(0, 1):
		hud.toast(m)

	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot="):
			_shot_path = a.trim_prefix("--screenshot=")
		elif a.begins_with("--demo="):
			_demo(a.trim_prefix("--demo="))


var _last_seed := 0


func _setup_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("1e2a36")
	sky_mat.sky_horizon_color = Color("8a7d6c")
	sky_mat.ground_horizon_color = Color("6b6458")
	sky_mat.ground_bottom_color = Color("1c2226")
	sky_mat.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("8f8a80")
	env.fog_density = 0.02
	env.fog_sky_affect = 0.3
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("f2c896")
	sun.light_energy = 1.0
	sun.rotation_degrees = Vector3(-28, -40, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)


func _on_world_changed() -> void:
	if Game.st.world_seed != _last_seed:
		_last_seed = Game.st.world_seed
		view.rebuild(Game.st)    # Ragnarök: neue Welt
	else:
		view.sync()
	if hud.selected >= 0:
		hud.show_tile(hud.selected)
	_on_mode(hud.mode)


func _on_tap(pos: Vector2) -> void:
	var i := rig.tile_under(pos)
	if i < 0:
		hud.set_mode("")
		hud.show_tile(-1)
		view.select(-1)
		return
	var st := Game.st
	if hud.mode == "scout":
		if Game.act("scout", i):
			hud.toast("Der Späher ist unterwegs.")
			hud.set_mode("")
		else:
			hud.toast("Dort kann kein Späher hin: nur Nebelfelder am Rand des Bekannten.")
		return
	if hud.mode != "":
		var t := hud.mode
		if Game.act("place", i, t):
			if not Economy.afford(st, Economy.cost(st, t)):
				hud.set_mode("")
		else:
			hud.toast("Hier geht das nicht.")
		return
	view.select(i)
	hud.show_tile(i)


## Zeigt im Baumodus an, wo gebaut werden kann und was es bringen würde.
func _on_mode(mode: String) -> void:
	for c in _hints.get_children():
		c.queue_free()
	if mode == "":
		return
	var st := Game.st
	for i in st.b.size():
		var ok := Economy.valid_scout(st, i) if mode == "scout" else Economy.valid(st, i, mode)
		if not ok:
			continue
		var p := Grid.world_pos(i) + Vector3(0, IslandView.H[st.terrain[i]] + 0.01, 0)
		var m := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.9, 0.9)
		m.mesh = pm
		m.material_override = IslandView.mat(Color("f0c860"), 0.28)
		m.position = p
		_hints.add_child(m)
		if mode != "scout":
			var d := Economy.delta(st, i, mode)
			if d > 0.001:
				var l := Label3D.new()
				l.text = "+%.2f" % d
				l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				l.font_size = 48
				l.pixel_size = 0.004
				l.outline_size = 10
				l.position = p + Vector3(0, 0.45, 0)
				_hints.add_child(l)


## Nur für Screenshots und Tests: springt an eine bestimmte Stelle der Saga.
func _demo(step: String) -> void:
	var st := Game.st
	if step == "origin":
		return
	if hud._origin_panel:
		hud._begin("fisher")
	else:
		Game.act("begin", "fisher", false)
	if step == "jarl":
		for k in 4:
			for r in Economy.RES:
				st.res[r] = maxf(st.res[r], 200.0)
			Saga.start(st)
			Economy.simulate(st, 100.0)
			Game.act("quest_choose", 1)
		hud._saga_panel.visible = false
	if step == "choice":
		Saga.start(st)
		Economy.simulate(st, 31.0)
		hud._saga_panel.visible = true
		hud._fill_saga()


func _process(delta: float) -> void:
	if _shot_path == "":
		return
	_shot_time += delta
	if _shot_time > 2.0:
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shot_path)
		print("Screenshot gespeichert: ", _shot_path)
		get_tree().quit()
