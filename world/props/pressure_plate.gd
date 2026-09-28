class_name PressurePlate
extends Node3D
## A big button in the ground that only the kart is heavy enough to press. Stays down once pressed.

signal pressed

@onready var _area: Area3D = $Area3D
@onready var _button: Node3D = $Button

var _is_pressed := false


func _ready() -> void:
	_area.body_entered.connect(func(_body: Node3D) -> void: press())


func is_pressed() -> bool:
	return _is_pressed


func press() -> void:
	if _is_pressed:
		return
	_is_pressed = true
	var tween := create_tween()
	tween.tween_property(_button, "position:y", _button.position.y - 0.25, 0.15)
	pressed.emit()
