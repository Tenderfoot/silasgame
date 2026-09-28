class_name Cage
extends Node3D
## Bars around a prize. open() lifts them away (hook it up to something like a pressure plate).

@onready var _bars: StaticBody3D = $Bars

var _is_open := false


func is_open() -> bool:
	return _is_open


func open() -> void:
	if _is_open:
		return
	_is_open = true
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(_bars, "position:y", 8.0, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(_bars.queue_free)
