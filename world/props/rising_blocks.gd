class_name RisingBlocks
extends Node3D
## A set of blocks hidden under the ground that pop up one after another when rise() is
## called (hook it up to something like a pressure plate). Each child is a CSGBox3D standing
## on the ground; it rises from underground to where it's placed in the scene.

## Seconds between one block and the next.
@export var stagger := 0.2
@export var rise_time := 0.45

var _risen := false


func _ready() -> void:
	for block: CSGBox3D in get_children():
		block.set_meta("home_y", block.position.y)
		# Sink it until its top is just below the ground.
		block.position.y -= block.position.y + block.size.y / 2.0 + 0.2
		block.visible = false


func is_risen() -> bool:
	return _risen


func rise() -> void:
	if _risen:
		return
	_risen = true
	var delay := 0.0
	for block: CSGBox3D in get_children():
		block.visible = true
		var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.tween_interval(delay)
		tween.tween_property(block, "position:y", block.get_meta("home_y"), rise_time) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		delay += stagger

