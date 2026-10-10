extends Node
## Autoload (GameState): the player's progress (balls collected, gates opened, trophies won), saved to disk.
## Start the game with `-- --reset-save` on the command line to wipe progress.

signal balls_changed(total: int)

const SAVE_PATH := "user://save.json"

## Where progress is saved. The scripted tests point this somewhere else.
var save_path := SAVE_PATH
## Turn off to keep progress in memory only (the scripted tests do this).
var persist := true
var total_balls := 0

var _collected := {}  # ball id -> value
var _opened_gates := {}  # gate id -> true
var _trophies := {}  # race id -> true


func _ready() -> void:
	if "--reset-save" in OS.get_cmdline_user_args():
		reset_progress()
	else:
		load_progress()


func is_collected(ball_id: String) -> bool:
	return _collected.has(ball_id)


func collect(ball_id: String, value: int) -> void:
	if _collected.has(ball_id):
		return
	_collected[ball_id] = value
	total_balls += value
	balls_changed.emit(total_balls)
	save_progress()


func is_gate_open(gate_id: String) -> bool:
	return _opened_gates.has(gate_id)


func open_gate(gate_id: String) -> void:
	_opened_gates[gate_id] = true
	save_progress()


func has_trophy(race_id: String) -> bool:
	return _trophies.has(race_id)


func award_trophy(race_id: String) -> void:
	_trophies[race_id] = true
	save_progress()


func reset_progress() -> void:
	_collected.clear()
	_opened_gates.clear()
	_trophies.clear()
	total_balls = 0
	balls_changed.emit(total_balls)
	save_progress()


func save_progress() -> void:
	if not persist:
		return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't save progress: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"version": 1, "collected": _collected, "opened_gates": _opened_gates, "trophies": _trophies}))


func load_progress() -> void:
	if not persist or not FileAccess.file_exists(save_path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not data is Dictionary:
		push_warning("Save file is unreadable; starting fresh.")
		return
	var collected: Variant = data.get("collected", {})
	var opened: Variant = data.get("opened_gates", {})
	var trophies: Variant = data.get("trophies", {})
	_collected = collected if collected is Dictionary else {}
	_opened_gates = opened if opened is Dictionary else {}
	_trophies = trophies if trophies is Dictionary else {}
	total_balls = 0
	for value: Variant in _collected.values():
		total_balls += int(value)
	balls_changed.emit(total_balls)
