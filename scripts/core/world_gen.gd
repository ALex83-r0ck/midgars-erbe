class_name WorldGen
extends RefCounted
## Erzeugt aus einem Startwert eine Insel: Gelände plus Fundorte (Hügelgräber, heilige Haine).
## Gleicher Startwert = gleiche Insel, auf jedem Gerät.


## Einfacher, plattformunabhängiger Zufallsgenerator.
class Lcg:
	var s: int

	func _init(seed_value: int) -> void:
		s = absi(seed_value) % 2147483646 + 1

	func next() -> float:
		s = s * 16807 % 2147483647
		return float(s) / 2147483647.0


## Weiches Wertrauschen für natürliche Formen.
class ValueNoise:
	var g: Array[float] = []
	var w: int
	var sc: float

	func _init(seed_value: int, scale: float) -> void:
		var r := WorldGen.Lcg.new(seed_value)
		sc = scale
		w = ceili(Grid.N / scale) + 3
		for k in w * w:
			g.append(r.next())

	func at(x: float, y: float) -> float:
		var fx := x / sc
		var fy := y / sc
		var ix := floori(fx)
		var iy := floori(fy)
		var u := _sm(fx - ix)
		var v := _sm(fy - iy)
		var a := g[iy * w + ix]
		var b := g[iy * w + ix + 1]
		var c := g[(iy + 1) * w + ix]
		var d := g[(iy + 1) * w + ix + 1]
		return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v

	static func _sm(t: float) -> float:
		return t * t * (3.0 - 2.0 * t)


static func generate(seed_value: int) -> Dictionary:
	var n := Grid.N
	var t: Array[String] = []
	for k in 40:
		var s := seed_value + k * 1013
		var h := ValueNoise.new(s, 4.0)
		var mn := ValueNoise.new(s + 1, 3.2)
		var fo := ValueNoise.new(s + 2, 2.8)
		var c := (n - 1) / 2.0
		t.clear()
		for y in n:
			for x in n:
				var d := Vector2(x - c, y - c).length() / c
				var e := h.at(x, y) * 0.55 + (1.0 - d) * 0.9
				if e < 0.45:
					t.append("water")
				elif mn.at(x, y) > 0.6 and d > 0.3:
					t.append("mount")
				elif fo.at(x, y) > 0.52:
					t.append("forest")
				else:
					t.append("meadow")
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				t[Grid.CENTER + dy * n + dx] = "meadow"
		_carve_fjord(t, Lcg.new(s + 3))
		if _good(t):
			break
	var r := Lcg.new(seed_value + 77)
	var poi := {}
	_pick(t, poi, r, "meadow", 4, "barrow")
	_pick(t, poi, r, "forest", 2, "grove")
	return {"terrain": t, "poi": poi}


## Gräbt einen gewundenen Fjord von der Küste bis zwei Felder vor das Langhaus.
## So hat jede Siedlung Wasser in der Nähe (Fischer, Schiffe, später Raubzüge).
static func _carve_fjord(t: Array[String], r: Lcg) -> void:
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var d: Vector2i = dirs[floori(r.next() * 4.0)]
	var side := Vector2i(d.y, d.x)
	var off := 0
	for step in range(2, Grid.C0 + 1):
		var x := Grid.C0 + d.x * step + side.x * off
		var y := Grid.C0 + d.y * step + side.y * off
		if x < 0 or y < 0 or x >= Grid.N or y >= Grid.N:
			break
		t[y * Grid.N + x] = "water"
		if step >= 4 and r.next() < 0.4:
			off = clampi(off + (1 if r.next() < 0.5 else -1), -1, 1)
			x = Grid.C0 + d.x * step + side.x * off
			y = Grid.C0 + d.y * step + side.y * off
			t[y * Grid.N + x] = "water"


static func _good(t: Array[String]) -> bool:
	var land := 0
	var meadow := 0
	var forest := 0
	var mount := 0
	var near_forest := 0
	for i in t.size():
		if t[i] != "water":
			land += 1

		match t[i]:
			"meadow": meadow += 1
			"forest":
				forest += 1
				if Grid.cheb(i, Grid.CENTER) <= 3:
					near_forest += 1
			"mount": mount += 1
	return land >= 85 and meadow >= 40 and forest >= 16 and mount >= 8 and near_forest >= 3


static func _pick(t: Array[String], poi: Dictionary, r: Lcg, kind: String, count: int, label: String) -> void:
	var cand: Array[int] = []
	for i in t.size():
		if t[i] == kind and Grid.cheb(i, Grid.CENTER) >= 4:
			cand.append(i)
	for k in count:
		if cand.is_empty():
			return
		var idx := floori(r.next() * cand.size())
		poi[cand[idx]] = label
		cand.remove_at(idx)
