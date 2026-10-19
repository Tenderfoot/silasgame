@tool
class_name Bouncer
extends Area3D
## An invisible bouncy zone that throws Pip, or his kart, into the air when they land in it.
## Put it on top of anything that should be bouncy (a spring, a bed). Its origin is the bottom
## of the zone, so place it on the bouncy surface.

signal bounced

## The zone's size in meters. Keep it fairly flat so a bounce carries Pip out of it, and
## landing again bounces him again.
@export var size := Vector3(3.0, 1.4, 3.0):
	set(value):
		size = value
		_rebuild()
@export var pip_bounce_speed := 18.0
@export var kart_bounce_speed := 11.0

var _shape: CollisionShape3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 6
	monitorable = false
	_rebuild()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).bounce(pip_bounce_speed)
	elif body.get_parent() is Kart:
		(body.get_parent() as Kart).launch(kart_bounce_speed)
	else:
		return
	bounced.emit()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape3D.new()
		_shape.shape = BoxShape3D.new()
		add_child(_shape)
	(_shape.shape as BoxShape3D).size = size
	_shape.position.y = size.y / 2.0
