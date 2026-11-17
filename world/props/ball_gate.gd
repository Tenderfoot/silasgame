class_name BallGate
extends Node3D
## A gate with a sign showing how many balls it needs. It opens when Pip (or his kart)
## comes close with enough balls, and stays open in the save.
## Set required_balls to 0 for a "coming soon" gate that never opens.

@export var required_balls := 15
## Name used in the save file. Defaults to the gate's path in the scene.
@export var gate_id := ""

@onready var _door: StaticBody3D = $Door
@onready var _door_shape: CollisionShape3D = $Door/CollisionShape3D
@onready var _label: Label3D = $Door/Sign/Count
@onready var _sign_ball: MeshInstance3D = $Door/Sign/Ball
@onready var _trigger: Area3D = $Trigger
@onready var _confetti: GPUParticles3D = $Confetti

var _is_open := false
var _visitors := 0


func _ready() -> void:
	_label.text = str(required_balls) if required_balls > 0 else "?"
	_sign_ball.visible = required_balls > 0
	if required_balls <= 0:
		_label.position.x = 0.0
	if required_balls > 0 and GameState.is_gate_open(get_id()):
		_is_open = true
		_door.position.y -= _door_height()
		_door_shape.disabled = true
	_trigger.body_entered.connect(func(_body: Node3D) -> void:
		_visitors += 1
		_try_open())
	_trigger.body_exited.connect(func(_body: Node3D) -> void: _visitors = maxi(_visitors - 1, 0))
	GameState.balls_changed.connect(func(_total: int) -> void: _try_open())


func get_id() -> String:
	return gate_id if not gate_id.is_empty() else str(get_path())


func is_open() -> bool:
	return _is_open


func _try_open() -> void:
	if _is_open or required_balls <= 0 or _visitors <= 0 or GameState.total_balls < required_balls:
		return
	_is_open = true
	GameState.open_gate(get_id())
	Sfx.play("gate")
	_label.modulate = Color(0.5, 1.0, 0.5)
	_confetti.restart()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(0.3)
	tween.tween_property(_door, "position:y", _door.position.y - _door_height(), 1.2) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: _door_shape.disabled = true)


func _door_height() -> float:
	return (_door_shape.shape as BoxShape3D).size.y + 0.1
