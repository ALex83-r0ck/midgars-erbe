extends Node3D
## Stilprobe: Langhaus, Langschiff und Bewohner in einer kleinen Szene am Fjord.
## Maus ziehen dreht die Kamera, Mausrad zoomt. In Godot: Szene scenes/style_sample.tscn öffnen und F6 drücken.
## Für Screenshots: -- --screenshot=pfad.png --angle=0..3

const FIG := 0.062   ## Menschengröße im Feldmaßstab (1,8 m ≈ 0,11 Felder)

var yaw := 0.7
var pitch := -0.32
var dist := 1.6
var target := Vector3(0.05, 0.12, 0.1)
var cam: Camera3D
var _shot := ""
var _t := 0.0
var _ship: Node3D
var _people: Array[Node3D] = []


func _ready() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("27374a")
	sky_mat.sky_horizon_color = Color("a8957c")
	sky_mat.ground_horizon_color = Color("6b6458")
	sky_mat.ground_bottom_color = Color("1c2226")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("8a8478")
	env.fog_density = 0.04
	env.ssao_enabled = true
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffd4a0")
	sun.light_energy = 1.4
	sun.rotation_degrees = Vector3(-24, -125, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 6.0
	add_child(sun)

	# Boden: Wiese als Kreis, dahinter der Fjord
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(24.0, 12.0)
	ground.mesh = pm
	var turf := ShaderMaterial.new()
	turf.shader = load("res://shaders/turf.gdshader")
	ground.material_override = turf
	ground.position = Vector3(0, 0, -5.3)
	add_child(ground)
	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(30, 30)
	water.mesh = wm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color("1a2e36")
	wmat.roughness = 0.35
	wmat.metallic = 0.0
	wmat.metallic_specular = 0.6
	water.material_override = wmat
	water.position = Vector3(0, -0.02, 0)
	add_child(water)
	# Strand
	var shore := MeshInstance3D.new()
	var sm := PlaneMesh.new()
	sm.size = Vector2(24.0, 0.14)
	shore.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color("3d3a30")
	smat.roughness = 1.0
	shore.material_override = smat
	shore.position = Vector3(0, -0.004, 0.76)
	shore.rotation.x = 0.05
	add_child(shore)

	var house := MeshInstance3D.new()
	house.mesh = LonghouseModel.mesh(2, true)
	house.position = Vector3(-0.2, 0, -0.35)
	house.rotation.y = 0.25
	add_child(house)
	var hut := MeshInstance3D.new()
	hut.mesh = LonghouseModel.mesh(1, false)
	hut.scale = Vector3.ONE * 0.6
	hut.position = Vector3(0.62, 0, -0.55)
	hut.rotation.y = -0.4
	add_child(hut)

	_ship = Node3D.new()
	var ship_mesh := MeshInstance3D.new()
	ship_mesh.mesh = LongshipModel.mesh(true)
	_ship.add_child(ship_mesh)
	_ship.position = Vector3(0.35, 0.0, 1.25)
	_ship.rotation.y = PI / 2 + 0.3
	_ship.scale = Vector3.ONE * 0.95
	add_child(_ship)

	var cast := [["warrior", 0, Vector3(0.12, 0, 0.32), 0.4], ["woman", 1, Vector3(0.0, 0, 0.36), 0.9],
		["child", 2, Vector3(-0.07, 0, 0.42), 0.5], ["man", 3, Vector3(0.3, 0, 0.6), -2.4], ["warrior", 4, Vector3(0.42, 0, 0.66), -2.0]]
	for c in cast:
		var m := MeshInstance3D.new()
		m.mesh = VikingModel.mesh(c[0], c[1])
		m.scale = Vector3.ONE * FIG
		m.position = c[2]
		m.rotation.y = c[3]
		add_child(m)
		_people.append(m)

	# Feuerstelle vor dem Haus
	var fire := OmniLight3D.new()
	fire.light_color = Color("ff9a40")
	fire.light_energy = 0.8
	fire.omni_range = 0.6
	fire.position = Vector3(-0.15, 0.05, 0.3)
	add_child(fire)
	var pit := MeshKit.new()
	pit.color = Color(0.45, 0.44, 0.42)
	for i in 9:
		var a := TAU * i / 9.0
		pit.ellipsoid("stone", Vector3(cos(a) * 0.028, 0.006, sin(a) * 0.028), Vector3(0.011, 0.008, 0.011), 6, 4, 0.25, i)
	pit.color = Color(0.25, 0.17, 0.1)
	for i in 3:
		var a := TAU * i / 3.0
		pit.tube("wood", [Vector3(cos(a) * 0.022, 0.004, sin(a) * 0.022), Vector3(0, 0.02, 0)], [0.004, 0.003], 5)
	var pm2 := MeshInstance3D.new()
	pm2.mesh = pit.commit()
	pm2.position = Vector3(-0.15, 0, 0.3)
	add_child(pm2)
	var flames := CPUParticles3D.new()
	flames.amount = 40
	flames.lifetime = 0.6
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.012
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.gravity = Vector3(0, 0.12, 0)
	flames.initial_velocity_min = 0.03
	flames.initial_velocity_max = 0.06
	flames.scale_amount_min = 0.6
	flames.scale_amount_max = 1.0
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.8, 0.3, 1.0))
	grad.set_color(1, Color(0.8, 0.2, 0.05, 0.0))
	flames.color_ramp = grad
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.026)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.vertex_color_use_as_albedo = true
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = fm
	flames.mesh = q
	flames.position = Vector3(-0.15, 0.015, 0.3)
	add_child(flames)

	cam = Camera3D.new()
	cam.fov = 38
	add_child(cam)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot="):
			_shot = a.trim_prefix("--screenshot=")
		elif a.begins_with("--angle="):
			var n := int(a.trim_prefix("--angle="))
			match n:
				1: yaw = -0.9; pitch = -0.25; dist = 1.3; target = Vector3(-0.1, 0.12, -0.2)
				2: yaw = 2.2; pitch = -0.18; dist = 0.9; target = Vector3(0.35, 0.12, 1.2)
				3: yaw = 0.3; pitch = -0.08; dist = 0.35; target = Vector3(0.06, 0.07, 0.35)
	_apply()


func _apply() -> void:
	pitch = clampf(pitch, -1.4, -0.02)
	var dir := Vector3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch))
	cam.position = target + dir * dist
	cam.look_at(target)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask != 0:
		yaw -= e.relative.x * 0.006
		pitch -= e.relative.y * 0.004
		_apply()
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			dist = maxf(0.25, dist * 0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			dist = minf(5.0, dist * 1.1)
		_apply()


func _process(delta: float) -> void:
	_t += delta
	_ship.position.y = sin(_t * 1.1) * 0.006
	_ship.rotation.z = sin(_t * 0.8) * 0.03
	for i in _people.size():
		_people[i].scale.y = FIG * (1.0 + sin(_t * 2.0 + i) * 0.006)
	if _shot != "" and _t > 1.5:
		get_viewport().get_texture().get_image().save_png(_shot)
		print("Screenshot gespeichert: ", _shot)
		get_tree().quit()
