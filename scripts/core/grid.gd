class_name Grid
extends RefCounted
## Das quadratische Spielfeld: Größe, Nachbarn, Umrechnung Feld <-> Welt.

const N := 15
const C0 := 7
const CENTER := C0 * N + C0

static var _nb: Array = []
static var _n4: Array = []


static func _build() -> void:
	for i in N * N:
		var x := gx(i)
		var y := gy(i)
		var all: Array[int] = []
		var straight: Array[int] = []
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dy == 0:
					continue
				var nx := x + dx
				var ny := y + dy
				if nx >= 0 and ny >= 0 and nx < N and ny < N:
					all.append(ny * N + nx)
					if dx == 0 or dy == 0:
						straight.append(ny * N + nx)
		_nb.append(all)
		_n4.append(straight)


## Die bis zu acht Nachbarfelder.
static func nb(i: int) -> Array:
	if _nb.is_empty():
		_build()
	return _nb[i]


## Die bis zu vier direkt angrenzenden Felder.
static func n4(i: int) -> Array:
	if _n4.is_empty():
		_build()
	return _n4[i]


static func gx(i: int) -> int:
	return i % N


static func gy(i: int) -> int:
	return floori(i / float(N))


## Schachbrett-Abstand zweier Felder.
static func cheb(a: int, b: int) -> int:
	return maxi(absi(gx(a) - gx(b)), absi(gy(a) - gy(b)))


static func world_pos(i: int) -> Vector3:
	return Vector3(gx(i) - C0, 0.0, gy(i) - C0)


static func tile_at(p: Vector3) -> int:
	var x := roundi(p.x) + C0
	var y := roundi(p.z) + C0
	if x < 0 or y < 0 or x >= N or y >= N:
		return -1
	return y * N + x
