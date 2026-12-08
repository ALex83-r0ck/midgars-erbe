class_name Content
extends RefCounted
## Lädt die Spielinhalte (Gebäude, Götter, Herkünfte) aus res://data.

static var buildings: Dictionary = {}
static var gods: Dictionary = {}
static var origins: Dictionary = {}
static var _loaded := false


static func load_all() -> void:
	if _loaded:
		return
	buildings = _read("res://data/buildings.json")
	gods = _read("res://data/gods.json")
	origins = _read("res://data/origins.json")
	_loaded = true


static func _read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Kann %s nicht lesen" % path)
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		return d
	push_error("%s ist kein gültiges JSON-Objekt" % path)
	return {}
