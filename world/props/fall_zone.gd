class_name FallZone
extends Area3D
## An invisible box under somewhere high up (like the sky islands). Falling into it fades
## Pip back to safe ground straight away, instead of a long drop to the bottom of the world.


func _ready() -> void:
	body_entered.connect(func(body: Node3D) -> void:
		if body.has_method("fall_out"):
			body.fall_out()
		elif body.get_parent().has_method("fall_out"):
			body.get_parent().fall_out())
