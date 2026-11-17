class_name Player
extends CharacterBody3D
## Pip on foot: run, jump, double jump, and a no-penalty respawn after falls.
## Tuned to be forgiving for a young player.

@export_group("Running")
@export var max_speed := 7.0
@export var ground_acceleration := 45.0
@export var ground_deceleration := 55.0
## Lets you steer in mid-air.
@export var air_acceleration := 25.0
## How quickly Pip turns to face the way he's running.
@export var turn_speed := 12.0

@export_group("Jumping")
## Gravity and jump speed are derived from these two, so tune height and timing directly.
@export var jump_height := 2.2
@export var jump_time_to_apex := 0.4
@export var double_jump_height := 1.8
@export var air_jumps := 1
## Falling faster than rising makes jumps feel less floaty.
@export var fall_gravity_multiplier := 1.5
## Upward speed is multiplied by this when jump is released early (1 = no short hops).
@export_range(0.0, 1.0) var jump_cut_multiplier := 0.75
@export var max_fall_speed := 30.0
## Grace period to still jump after running off a ledge.
@export var coyote_time := 0.15
## A jump pressed this long before landing still counts.
@export var jump_buffer_time := 0.15

@export_group("Respawn")
## Falling below this height respawns Pip at the last safe ground.
@export var kill_height := -15.0
## Ground must exist this far out on all sides for a spot to count as safe.
@export var safe_ground_check_radius := 0.45

@onready var _model: Node3D = $Model
@onready var _visual: Node3D = $Model/Visual
@onready var _camera_rig: PlayerCamera = $CameraRig
@onready var _shadow_ray: RayCast3D = $ShadowRay
@onready var _blob_shadow: Decal = $BlobShadow

var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0
var _air_jumps_used := 0
var _is_jumping := false
var _was_on_floor := true
var _safe_position := Vector3.ZERO
var _safe_check_timer := 0.0
var _respawning := false
var _squash_tween: Tween
var _spin_tween: Tween


func _ready() -> void:
	_safe_position = global_position


## Turn Pip's on-foot body on or off (off while he's driving).
func set_active(active: bool) -> void:
	visible = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	# Left-behind body mustn't pick up balls or trigger gates while Pip is driving.
	$CollisionShape3D.set_deferred("disabled", not active)


## Put Pip at `at` facing `yaw` and send him flying with `launch_velocity` (e.g. hopping out of the kart).
func place_and_launch(at: Vector3, launch_velocity: Vector3, yaw: float) -> void:
	global_position = at
	velocity = launch_velocity
	_model.rotation.y = yaw
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_air_jumps_used = 0
	_is_jumping = false
	_was_on_floor = false
	reset_physics_interpolation()
	_camera_rig.look_along(yaw)
	_squash(Vector3(0.8, 1.25, 0.8))


## Which way Pip is facing, in radians around the Y axis (0 = facing -Z).
func get_facing_yaw() -> float:
	return _model.global_rotation.y


func get_safe_position() -> Vector3:
	return _safe_position


func is_respawning() -> bool:
	return _respawning


func get_camera() -> Camera3D:
	return _camera_rig.get_camera()


## Throw Pip straight up (bouncy clouds). Refreshes his double jump.
func bounce(up_speed: float) -> void:
	velocity.y = up_speed
	Sfx.play("bounce", randf_range(0.95, 1.05))
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_air_jumps_used = 0
	_is_jumping = false
	_squash(Vector3(0.8, 1.25, 0.8))


## Fell somewhere he can't come back from: fade and put him back on safe ground.
func fall_out() -> void:
	if not _respawning:
		_respawn()


## A quick side-to-side wobble to say "can't do that here".
func wobble() -> void:
	if _spin_tween:
		_spin_tween.kill()
	_spin_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for angle: float in [0.3, -0.3, 0.15, 0.0]:
		_spin_tween.tween_property(_visual, "rotation:z", angle, 0.06)


func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_apply_gravity(delta)
	if not _respawning:
		_handle_jump()
		_handle_movement(delta)

	var fall_speed := -velocity.y
	move_and_slide()

	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor and fall_speed > 4.0:
		Sfx.play("land", randf_range(0.9, 1.1), linear_to_db(clampf(fall_speed / 16.0, 0.35, 1.0)))
	if on_floor and not _was_on_floor and fall_speed > 6.0:
		_squash(Vector3(1.25, 0.75, 1.25))
	_was_on_floor = on_floor

	_update_safe_position(delta)
	_update_shadow()
	if global_position.y < kill_height and not _respawning:
		_respawn()


func _gravity() -> float:
	return 2.0 * jump_height / (jump_time_to_apex * jump_time_to_apex)


func _jump_velocity(height: float) -> float:
	return sqrt(2.0 * _gravity() * height)


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
		_air_jumps_used = 0
		_is_jumping = false
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)
	if not _respawning and Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	var gravity := _gravity()
	if velocity.y < 0.0:
		gravity *= fall_gravity_multiplier
	velocity.y = maxf(velocity.y - gravity * delta, -max_fall_speed)


func _handle_jump() -> void:
	# Releasing jump early while rising gives a shorter hop.
	if _is_jumping and velocity.y > 0.0 and not Input.is_action_pressed("jump"):
		velocity.y *= jump_cut_multiplier
		_is_jumping = false

	if _jump_buffer_timer <= 0.0:
		return
	if _coyote_timer > 0.0:
		_jump(jump_height)
		Sfx.play("jump", randf_range(0.95, 1.05))
	elif _air_jumps_used < air_jumps:
		_air_jumps_used += 1
		_jump(double_jump_height)
		_spin()
		Sfx.play("double_jump")


func _jump(height: float) -> void:
	velocity.y = _jump_velocity(height)
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_is_jumping = true
	_squash(Vector3(0.8, 1.25, 0.8))


func _handle_movement(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var camera_basis := _camera_rig.global_basis
	var forward := Vector3(-camera_basis.z.x, 0.0, -camera_basis.z.z).normalized()
	var right := Vector3(camera_basis.x.x, 0.0, camera_basis.x.z).normalized()
	var direction := right * input.x - forward * input.y

	var rate := air_acceleration
	if is_on_floor():
		rate = ground_acceleration if direction != Vector3.ZERO else ground_deceleration
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(direction * max_speed, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if direction.length_squared() > 0.0001:
		var target_yaw := atan2(-direction.x, -direction.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))


## Remember where Pip is standing if there's solid ground all around him.
func _update_safe_position(delta: float) -> void:
	_safe_check_timer -= delta
	if not is_on_floor() or _respawning or _safe_check_timer > 0.0:
		return
	_safe_check_timer = 0.1
	# A moving floor (the toy train, moving platforms) won't be there later, so it's never safe
	# ground, even at the moment it stops to turn round.
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() is AnimatableBody3D:
			return

	var space := get_world_3d().direct_space_state
	var r := safe_ground_check_radius
	for offset: Vector3 in [Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
		var from := global_position + offset + Vector3.UP * 0.5
		var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN, 1)
		var hit := space.intersect_ray(query)
		if hit.is_empty() or hit.collider is AnimatableBody3D:
			return
	_safe_position = global_position


## Keep a round shadow on the ground directly below Pip so landings are easy to judge.
func _update_shadow() -> void:
	_shadow_ray.force_raycast_update()
	if not _shadow_ray.is_colliding():
		_blob_shadow.visible = false
		return
	var hit := _shadow_ray.get_collision_point()
	var height := global_position.y - hit.y
	var size := 0.9 * clampf(1.0 - height * 0.04, 0.5, 1.0)
	_blob_shadow.visible = true
	_blob_shadow.global_position = hit
	_blob_shadow.size = Vector3(size, 1.0, size)


func _respawn() -> void:
	_respawning = true
	Sfx.play("fall")
	await ScreenFader.fade_through(_teleport_to_safe_position)
	_respawning = false


func _teleport_to_safe_position() -> void:
	global_position = _safe_position
	Sfx.play("pop")
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	_camera_rig.snap_to_target()


func _squash(squashed_scale: Vector3) -> void:
	if _squash_tween:
		_squash_tween.kill()
	_visual.scale = squashed_scale
	_squash_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_squash_tween.tween_property(_visual, "scale", Vector3.ONE, 0.35) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _spin() -> void:
	if _spin_tween:
		_spin_tween.kill()
	_visual.rotation.y = 0.0
	_spin_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_spin_tween.tween_property(_visual, "rotation:y", -TAU, 0.35) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_spin_tween.tween_callback(func() -> void: _visual.rotation.y = 0.0)
