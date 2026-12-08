class_name VikingModel
extends RefCounted
## Bewohner in Wikingerkleidung, in Metern (Erwachsene ~1,8 m), Blick nach +z.
## Arten: man, woman, child, warrior. variant wählt Farben (Stoffe waren gefärbt: Krapprot, Waid, Ocker, Naturwolle).

const CLOTH := [Color(0.45, 0.16, 0.12), Color(0.2, 0.28, 0.42), Color(0.55, 0.45, 0.25), Color(0.62, 0.58, 0.5), Color(0.28, 0.33, 0.22)]
const HAIR := [Color(0.55, 0.38, 0.2), Color(0.75, 0.6, 0.35), Color(0.25, 0.17, 0.1), Color(0.6, 0.25, 0.1), Color(0.5, 0.48, 0.45)]
const SKIN := [Color(0.88, 0.7, 0.58), Color(0.8, 0.6, 0.48), Color(0.92, 0.76, 0.65)]

static var _cache: Dictionary = {}


static func mesh(kind: String, variant: int) -> ArrayMesh:
	var key := "%s%d" % [kind, variant]
	if not _cache.has(key):
		_cache[key] = _build(kind, variant)
	return _cache[key]


static func _build(kind: String, v: int) -> ArrayMesh:
	var k := MeshKit.new()
	var tunic: Color = CLOTH[v % CLOTH.size()]
	var trousers: Color = CLOTH[(v + 2) % CLOTH.size()] * 0.8
	var hair: Color = HAIR[v % HAIR.size()]
	var skin: Color = SKIN[v % SKIN.size()]
	var female := kind == "woman"
	var child := kind == "child"
	var s := 0.62 if child else (0.94 if female else 1.0)
	k.xf = Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)
	var head_r := 0.115 * (1.25 if child else 1.0)

	# Beine mit Wickelgamaschen, Lederschuhe
	for sx: float in [-1.0, 1.0]:
		var hip := Vector3(sx * 0.085, 0.92, 0)
		var knee := Vector3(sx * 0.09, 0.5, 0.02)
		var ankle := Vector3(sx * 0.09, 0.09, 0)
		k.color = trousers
		if not female:
			k.tube("cloth", [hip, hip.lerp(knee, 0.5), knee], [0.085, 0.075, 0.062], 9)
		k.color = Color(0.7, 0.64, 0.52) if not female else trousers
		k.tube("cloth", [knee, knee.lerp(ankle, 0.5), ankle], [0.058, 0.052, 0.045], 9)
		k.color = Color(0.3, 0.2, 0.13)
		k.ellipsoid("cloth", Vector3(sx * 0.09, 0.04, 0.04), Vector3(0.055, 0.045, 0.12), 9, 5)

	# Körper: Tunika (Männer, bis über die Knie) oder Kleid mit Trägerschürze (Frauen)
	var body := []
	var prof := [[0.62 if not female else 0.07, 0.24 if not female else 0.26, 0.2], [0.85, 0.2, 0.15], [0.98, 0.17, 0.12],
		[1.15, 0.18, 0.12], [1.32, 0.2, 0.13], [1.44, 0.2, 0.12], [1.5, 0.12, 0.08], [1.55, 0.055, 0.05]]
	if female:
		prof = [[0.07, 0.27, 0.22], [0.45, 0.22, 0.17], [0.85, 0.18, 0.13], [0.98, 0.15, 0.11],
			[1.15, 0.16, 0.12], [1.3, 0.18, 0.13], [1.42, 0.18, 0.11], [1.48, 0.11, 0.08], [1.53, 0.05, 0.045]]
	for p in prof:
		body.append(MeshKit.ring(Vector3(0, p[0], 0), Vector3.UP, p[1], p[2], 14, Vector3.BACK))
	k.color = tunic
	k.loft("cloth", body, true, Vector3.ZERO, 3.0)
	# Gürtel mit Schnalle
	k.color = Color(0.32, 0.21, 0.13)
	var belt_ring := []
	for y in [0.94, 0.98]:
		belt_ring.append(MeshKit.ring(Vector3(0, y, 0), Vector3.UP, 0.176 if not female else 0.16, 0.126 if not female else 0.118, 14, Vector3.BACK))
	k.loft("cloth", belt_ring, true)
	k.color = Color(0.8, 0.65, 0.3)
	k.ellipsoid("metal", Vector3(0, 0.96, 0.128), Vector3(0.022, 0.02, 0.01), 7, 4)
	if female:
		# Trägerschürze und Ovalfibeln
		var apron := []
		for p in [[0.3, 0.235, 0.19], [0.85, 0.19, 0.145], [1.15, 0.17, 0.13], [1.33, 0.19, 0.14]]:
			apron.append(MeshKit.ring(Vector3(0, p[0], 0.0), Vector3.UP, p[1], p[2], 14, Vector3.BACK))
		k.color = CLOTH[(v + 1) % CLOTH.size()]
		k.loft("cloth", apron, true, Vector3.ZERO, 3.0)
		k.color = Color(0.78, 0.62, 0.28)
		for sx: float in [-1.0, 1.0]:
			k.ellipsoid("metal", Vector3(sx * 0.085, 1.3, 0.13), Vector3(0.035, 0.025, 0.018), 8, 5)
		k.color = Color(0.7, 0.2, 0.15)
		k.tube("cloth", [Vector3(-0.08, 1.29, 0.145), Vector3(0, 1.22, 0.16), Vector3(0.08, 1.29, 0.145)], [0.006, 0.006, 0.006], 5, false)

	# Arme
	for sx: float in [-1.0, 1.0]:
		var sh := Vector3(sx * 0.2, 1.42, 0)
		var el := Vector3(sx * 0.25, 1.15, -0.02)
		var wr := Vector3(sx * 0.24, 0.9, 0.05)
		k.color = tunic
		k.tube("cloth", [sh, sh.lerp(el, 0.5), el, el.lerp(wr, 0.6), wr], [0.06, 0.055, 0.048, 0.045, 0.042], 8)
		k.color = skin
		k.ellipsoid("skin", wr + Vector3(0, -0.06, 0.01), Vector3(0.042, 0.065, 0.035), 8, 5)

	# Umhang mit Fibel (nicht bei Kindern)
	if not child:
		var cl := []
		for i in 6:
			var y := 1.48 - i * 0.16
			var w := 0.2 + i * 0.035
			var row := PackedVector3Array()
			for j in 9:
				var a := PI * (0.12 + 0.76 * j / 8.0)
				row.append(Vector3(cos(a) * w, y, -sin(a) * (0.13 + i * 0.012) - 0.01))
			cl.append(row)
		k.color = CLOTH[(v + 3) % CLOTH.size()] * 0.75
		k.loft("cloth", cl, false, Vector3(0, 0, -1), 2.0)
		k.color = Color(0.8, 0.65, 0.3)
		k.disc("metal", Vector3(0.14, 1.46, 0.06), Vector3(0, 0.3, 1), 0.025, 0.008, 10)

	# Hals und Kopf
	k.color = skin
	k.tube("skin", [Vector3(0, 1.5, 0), Vector3(0, 1.6, 0.005)], [0.05, 0.048], 8)
	var hc := Vector3(0, 1.6 + head_r * 0.95, 0.01)
	k.ellipsoid("skin", hc, Vector3(head_r * 0.85, head_r, head_r * 0.95), 12, 8)
	k.ellipsoid("skin", hc + Vector3(0, -0.01, head_r * 0.92), Vector3(0.018, 0.03, 0.022), 6, 4)   # Nase
	k.color = Color(0.15, 0.2, 0.25)
	for sx: float in [-1.0, 1.0]:
		k.ellipsoid("skin", hc + Vector3(sx * 0.038, 0.02, head_r * 0.82), Vector3(0.011, 0.008, 0.006), 6, 4)
		k.color = skin * 0.95
		k.ellipsoid("skin", hc + Vector3(sx * head_r * 0.83, 0.0, 0), Vector3(0.015, 0.03, 0.02), 6, 4)  # Ohren
		k.color = Color(0.15, 0.2, 0.25)

	# Haare und Bart
	k.color = hair
	k.ellipsoid("hair", hc + Vector3(0, 0.03, -0.015), Vector3(head_r * 0.9, head_r * 0.85, head_r * 0.95), 12, 7)
	if female:
		for sx: float in [-1.0, 1.0]:
			var p := []
			var r := []
			for i in 8:
				p.append(hc + Vector3(sx * (0.08 + i * 0.006), -0.04 - i * 0.05, 0.04 - i * 0.004))
				r.append(0.025 - i * 0.002)
			k.tube("hair", p, r, 7)
	elif kind == "man" or kind == "warrior":
		var beard := []
		for p in [[0.0, 0.085, 0.07], [-0.06, 0.08, 0.07], [-0.12, 0.06, 0.05], [-0.18, 0.03, 0.03], [-0.22, 0.01, 0.01]]:
			beard.append(MeshKit.ring(hc + Vector3(0, p[0], head_r * 0.55), Vector3.UP, p[1], p[2], 10, Vector3.BACK))
		k.loft("hair", beard, true, Vector3.ZERO, 1.0, true)
		k.tube("hair", [hc + Vector3(-0.045, -0.035, head_r * 0.92), hc + Vector3(0, -0.028, head_r * 0.98), hc + Vector3(0.045, -0.035, head_r * 0.92)], [0.012, 0.016, 0.012], 6)

	if kind == "warrior":
		# Spangenhelm mit Nasenschutz (keine Hörner: die sind eine Erfindung des 19. Jahrhunderts)
		k.color = Color(0.55, 0.55, 0.55)
		var helm := []
		for i in 6:
			var t := i / 5.0
			var y := hc.y + 0.02 + t * head_r * 1.05
			var r := head_r * 1.02 * sqrt(maxf(0.0, 1.0 - t * t * 0.95))
			helm.append(MeshKit.ring(Vector3(0, y, hc.z - 0.005), Vector3.UP, r, r * 1.06, 14, Vector3.BACK))
		k.loft("metal", helm, true, Vector3.ZERO, 1.0, true)
		k.box("metal", hc + Vector3(0, 0.0, head_r * 1.0), Vector3(0.02, 0.09, 0.012))
		# Rundschild auf dem Rücken, Axt in der Hand
		k.color = Color(0.6, 0.14, 0.1)
		k.disc("wood", Vector3(0, 1.15, -0.25), Vector3(0, 0.1, -1), 0.4, 0.02, 20)
		k.color = Color(0.6, 0.6, 0.6)
		k.ellipsoid("metal", Vector3(0, 1.15, -0.27), Vector3(0.06, 0.06, 0.04), 9, 5)
		k.color = Color(0.45, 0.32, 0.2)
		k.tube("wood", [Vector3(0.24, 0.78, 0.08), Vector3(0.24, 1.35, 0.1)], [0.016, 0.014], 6)
		k.color = Color(0.6, 0.6, 0.62)
		k.box("metal", Vector3(0.24, 1.3, 0.18), Vector3(0.012, 0.13, 0.14), Basis(Vector3.RIGHT, -0.2))
	return k.commit()
