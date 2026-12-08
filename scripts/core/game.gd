extends Node
## Autoload "Game": hält den Spielstand, lässt die Zeit laufen, speichert und meldet Änderungen.

signal state_changed               ## Werte haben sich geändert (mehrmals pro Sekunde)
signal world_changed               ## Gebäude oder Karte haben sich geändert
signal tiles_revealed(tiles: Array)
signal message(text: String)

const SAVE_PATH := "user://spielstand.json"
const MAX_OFFLINE := 12.0 * 3600.0

var st: GameState
var last_outcome := ""   ## Ausgang der letzten Saga-Entscheidung
var _acc := 0.0
var _save_acc := 0.0


func _ready() -> void:
	Content.load_all()
	if not load_game():
		st = Economy.new_world(randi())
	var away := Time.get_unix_time_from_system() - st.t
	if away > 60.0:
		_catch_up(minf(away, MAX_OFFLINE))
	st.t = Time.get_unix_time_from_system()


func _process(delta: float) -> void:
	_acc += delta
	if _acc >= 0.25:
		var scouts := st.scouts.size()
		Economy.simulate(st, _acc)
		_acc = 0.0
		_flush()
		if scouts != st.scouts.size():
			world_changed.emit()
		state_changed.emit()
	_save_acc += delta
	if _save_acc >= 5.0:
		_save_acc = 0.0
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()
	elif what == NOTIFICATION_APPLICATION_RESUMED and st:
		var away := Time.get_unix_time_from_system() - st.t
		if away > 60.0:
			_catch_up(minf(away, MAX_OFFLINE))


func _catch_up(seconds: float) -> void:
	var before := st.res.duplicate()
	Economy.simulate(st, seconds)
	var parts: Array[String] = []
	for r in Economy.RES:
		var gain: float = st.res[r] - before[r]
		if gain > 0.5:
			parts.append("+%d %s" % [roundi(gain), Economy.RES_NAME[r]])
	var h := floori(seconds / 3600.0)
	var m := floori(fmod(seconds, 3600.0) / 60.0)
	var when := ("%d h %d min" % [h, m]) if h > 0 else ("%d min" % m)
	var msg := "Während du fort warst (%s): %s." % [when, ", ".join(parts) if parts.size() > 0 else "kaum Fortschritt"]
	Economy.log_msg(st, msg)
	st.events.append(msg)
	st.t = Time.get_unix_time_from_system()


func _flush() -> void:
	if st.world_dirty:
		st.world_dirty = false
		world_changed.emit()
	if st.revealed.size() > 0:
		tiles_revealed.emit(st.revealed.duplicate())
		st.revealed.clear()
		world_changed.emit()
	for m in st.events:
		message.emit(m)
	st.events.clear()


## Führt eine Spielaktion aus und meldet das Ergebnis. Gibt zurück, ob sie geklappt hat.
func act(action: String, a: Variant = null, b: Variant = null) -> bool:
	var ok := false
	match action:
		"place": ok = Economy.place(st, a, b)
		"upgrade": ok = Economy.upgrade(st, a)
		"demolish": ok = Economy.demolish(st, a)
		"scout": ok = Economy.send_scout(st, a)
		"offer": ok = Economy.offer(st, a)
		"begin":
			Saga.begin(st, a, b)
			ok = true
		"quest_start": ok = Saga.start(st)
		"recruit": ok = War.recruit(st, a)
		"raid": ok = War.send_raid(st, a, b)
		"quest_choose":
			last_outcome = Saga.choose(st, a)
			ok = last_outcome != ""
		"ragnarok":
			var ns := Economy.ragnarok(st, randi())
			if ns:
				st = ns
				ok = true
	if ok:
		world_changed.emit()
		state_changed.emit()
		save_game()
	return ok


func save_game() -> void:
	if st == null:
		return
	st.t = Time.get_unix_time_from_system()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(st.to_dict()))


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var d: Variant = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary):
		return false
	var s := GameState.from_dict(d)
	if s == null:
		return false
	st = s
	return true
