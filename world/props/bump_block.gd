class_name BumpBlock
extends StaticBody3D
## A floating gold block with a ball hidden inside. Jump up into it from underneath and the
## ball pops out (and is collected). Once it's empty the block turns brown, and stays that
## way in the save, because the ball inside is remembered.

@onready var _mesh: MeshInstance3D = $Mesh
@onready var _underside: Area3D = $Underside
@onready var _ball: Ball = $Ball

const USED_COLOR := Color(0.82, 0.6, 0.42)

var _used := false


func _ready() -> void:
	# The ball frees itself if it was collected before (it's in the save).
	if _ball.is_queued_for_deletion():
		_use_up()
	else:
		_ball.monitoring = false
		_ball.visible = false
	_underside.body_entered.connect(func(body: Node3D) -> void:
		if body is Player and (body as Player).velocity.y > 0.0:
			bump())


func is_used() -> bool:
	return _used


func bump() -> void:
	if _used:
		return
	_use_up()
	var ball := _ball
	ball.visible = true
	var pop := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	pop.tween_property(ball, "position:y", ball.position.y + 2.2, 0.25).set_ease(Tween.EASE_OUT)
	pop.tween_callback(ball.collect)
	var bob := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	bob.tween_property(_mesh, "position:y", 0.4, 0.08).set_ease(Tween.EASE_OUT)
	bob.tween_property(_mesh, "position:y", 0.0, 0.12).set_ease(Tween.EASE_IN)


func _use_up() -> void:
	_used = true
	var material := StandardMaterial3D.new()
	material.albedo_color = USED_COLOR
	material.roughness = 0.9
	material.emission_enabled = true
	material.emission = USED_COLOR * 0.25
	_mesh.material_override = material
	for icon in _mesh.get_children():
		(icon as Node3D).visible = false
