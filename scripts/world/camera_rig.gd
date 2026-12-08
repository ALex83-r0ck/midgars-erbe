class_name CameraRig
extends Node3D
## Kamera, die um einen Punkt kreist.
## Maus: linke Taste ziehen = schwenken, rechte Taste ziehen = drehen, Rad = zoomen.
## Touch: ein Finger = schwenken, zwei Finger = zoomen und drehen. Kurzes Tippen = Feld wählen.

signal tapped(screen_pos: Vector2)

const TAP_MOVE := 12.0

@export var min_dist := 5.0
@export var max_dist := 22.0
@export var bounds := 8.0

var dist := 13.0
var yaw := 0.6
var pitch := -0.95
var cam: Camera3D

var _touches: Dictionary = {}
var _press_pos := Vector2.ZERO
var _moved := 0.0
var _pinch_d := 0.0
var _pinch_a := 0.0
var _drag_button := 0


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	_apply()


func _apply() -> void:
	dist = clampf(dist, min_dist, max_dist)
	pitch = clampf(pitch, -1.35, -0.45)
	position.x = clampf(position.x, -bounds, bounds)
	position.z = clampf(position.z, -bounds, bounds)
	rotation = Vector3(pitch, yaw, 0)
	cam.position = Vector3(0, 0, dist)


func _pan(rel: Vector2) -> void:
	var k := dist * 0.0016
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	position -= (right * rel.x + fwd * rel.y) * k
	_apply()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			dist *= 0.9
			_apply()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			dist *= 1.1
			_apply()
		elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if e.pressed:
				_drag_button = e.button_index
				_press_pos = e.position
				_moved = 0.0
			else:
				if e.button_index == MOUSE_BUTTON_LEFT and _moved < TAP_MOVE:
					tapped.emit(e.position)
				_drag_button = 0
	elif e is InputEventMouseMotion and _drag_button != 0:
		_moved += e.relative.length()
		if _drag_button == MOUSE_BUTTON_LEFT:
			_pan(e.relative)
		else:
			yaw -= e.relative.x * 0.006
			pitch -= e.relative.y * 0.004
			_apply()
	elif e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = e.position
			if _touches.size() == 1:
				_press_pos = e.position
				_moved = 0.0
			elif _touches.size() == 2:
				_moved = TAP_MOVE  # zwei Finger sind nie ein Tippen
				_pinch_start()
		else:
			if _touches.size() == 1 and _moved < TAP_MOVE:
				tapped.emit(e.position)
			_touches.erase(e.index)
			if _touches.size() == 2:
				_pinch_start()
	elif e is InputEventScreenDrag:
		_touches[e.index] = e.position
		if _touches.size() == 1:
			_moved += e.relative.length()
			_pan(e.relative)
		elif _touches.size() >= 2:
			var p: Array = _touches.values()
			var d: float = p[0].distance_to(p[1])
			var a: float = (p[1] - p[0]).angle()
			if _pinch_d > 0.0:
				dist *= _pinch_d / maxf(d, 1.0)
				yaw -= a - _pinch_a
			_pinch_d = d
			_pinch_a = a
			_apply()


func _pinch_start() -> void:
	var p: Array = _touches.values()
	_pinch_d = p[0].distance_to(p[1])
	_pinch_a = (p[1] - p[0]).angle()


## Welches Feld liegt unter dieser Bildschirmposition? -1 wenn keines.
func tile_under(screen_pos: Vector2) -> int:
	var from := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	if absf(dir.y) < 1e-4:
		return -1
	var t := -from.y / dir.y
	if t < 0.0:
		return -1
	return Grid.tile_at(from + dir * t)
