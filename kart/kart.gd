class_name Kart
extends Node3D
## Arcade kart. An invisible frictionless ball does the physics (collisions, ramps, bumps)
## and this node follows it, lining the kart model up with the ground and leaning for show.

@export_group("Speed")
@export var max_speed := 22.0
@export var acceleration := 14.0
@export var coast_deceleration := 6.0
@export var brake_deceleration := 30.0
@export var max_reverse_speed := 8.0
@export var reverse_acceleration := 10.0
## How quickly a parked kart (nobody driving) rolls to a stop.
@export var parked_deceleration := 15.0
## Assist: drive forward automatically so only steering is needed. Braking still works.
## Waits for the player to touch a control first (at the start and after a reset).
@export var auto_accelerate := false

@export_group("Steering")
## Turn rate in radians per second at full lock.
@export var turn_rate := 2.2
## Steering fades out below this speed so the kart can't spin on the spot.
@export var full_turn_speed := 6.0
## How quickly the kart's motion swings round to match where it's pointing (per second).
## Higher = grippier. Slip angle in a turn is roughly turn rate / grip.
@export var grip := 20.0
@export_range(0.0, 1.0) var air_control := 0.4

@export_group("Drifting")
@export var drift_min_speed := 8.0
## Turn rate multiplier while drifting, from stick pushed out of the drift (min) to into it (max).
@export var drift_turn_min := 0.5
@export var drift_turn_max := 1.4
## Lower grip while drifting makes the kart slide.
@export var drift_grip := 6.0
## Seconds of drifting to reach each mini-turbo level.
@export var drift_charge_level_1 := 0.6
@export var drift_charge_level_2 := 1.5
@export var boost_time_level_1 := 0.6
@export var boost_time_level_2 := 1.2
@export var boost_speed_multiplier := 1.35
@export var boost_acceleration := 40.0

@export_group("Sound")
## Only Pip's kart makes sounds; AI racers turn this off.
@export var makes_sounds := true
## Engine volume (dB) at full speed. It's a little quieter when slow.
@export_range(-40.0, 6.0) var engine_volume_db := -16.0
## Engine pitch when idling and at top speed.
@export var engine_pitch_idle := 0.7
@export var engine_pitch_top := 1.6

@export_group("Physics")
@export var gravity_multiplier := 2.0
## Falling below this height resets the kart to the last safe spot.
@export var kill_height := -20.0

const BALL_RADIUS := 0.5
const SPARK_COLORS: Array[Color] = [Color(1, 1, 1), Color(0.3, 0.6, 1.0), Color(1.0, 0.55, 0.1)]

## When false the kart is parked: it ignores the controls, coasts to a stop and has no driver.
@export var player_controlled := true:
	set(value):
		player_controlled = value
		if is_node_ready():
			_driver.visible = value
			if not value:
				_clear_drive_state()

## Ignore the controls, e.g. during a race countdown. The kart still coasts and can be bumped.
var controls_locked := false
## Drive from the autopilot_* values below instead of the controller (AI racers, or Pip after a race).
var autopilot := false
## Autopilot steering, from -1 (full right) to 1 (full left).
var autopilot_steer := 0.0
var autopilot_throttle := 0.0
var autopilot_drift := false

## Which way the kart points, in radians around the Y axis (0 = facing -Z).
var heading := 0.0

var _engine: AudioStreamPlayer
var _last_drift_level := 0

@onready var _ball: RigidBody3D = $Ball
@onready var _ball_shape: CollisionShape3D = $Ball/CollisionShape3D
@onready var _ground_ray: RayCast3D = $Ball/GroundRay
@onready var _shadow_ray: RayCast3D = $Ball/ShadowRay
@onready var _blob_shadow: Decal = $BlobShadow
@onready var _model: Node3D = $Model
@onready var _body: Node3D = $Model/Body
@onready var _front_wheels: Array[Node3D] = [$Model/Body/WheelFL, $Model/Body/WheelFR]
@onready var _wheel_spinners: Array[Node3D] = [
	$Model/Body/WheelFL/Spin, $Model/Body/WheelFR/Spin, $Model/Body/WheelRL/Spin, $Model/Body/WheelRR/Spin]
@onready var _wheel_radii: Array[float] = [0.26, 0.26, 0.36, 0.36]
@onready var _sparks: Array[GPUParticles3D] = [$Model/Body/SparksLeft, $Model/Body/SparksRight]
@onready var _boost_flame: Node3D = $Model/Body/BoostFlame
@onready var _camera_rig: KartCamera = $CameraRig
@onready var _driver: Node3D = $Model/Body/Driver
@onready var _poof: GPUParticles3D = $Poof

var _grounded := false
var _steer := 0.0
var _drifting := false
var _drift_direction := 0.0
var _drift_charge := 0.0
var _boost_timer := 0.0
var _visual_up := Vector3.UP
var _safe_position := Vector3.ZERO
var _safe_heading := 0.0
var _safe_check_timer := 0.0
var _resetting := false
var _auto_accelerate_armed := false
var _stowed := false
var _hop_tween: Tween


func _ready() -> void:
	heading = global_rotation.y
	_ball.global_position = global_position + Vector3.UP * BALL_RADIUS
	_ball.gravity_scale = gravity_multiplier
	_safe_position = _ball.global_position
	_safe_heading = heading
	_boost_flame.visible = false
	_driver.visible = player_controlled
	_update_visuals(0.0)
	_engine = AudioStreamPlayer.new()
	_engine.name = "Engine"
	_engine.stream = preload("res://assets/sounds/engine.wav")
	_engine.volume_db = engine_volume_db
	add_child(_engine)


## Take the kart out of the world until it's summoned.
func stow() -> void:
	_stowed = true
	player_controlled = false
	visible = false
	_ball.freeze = true
	_ball.linear_velocity = Vector3.ZERO
	_ball_shape.set_deferred("disabled", true)
	_clear_drive_state()


func is_stowed() -> bool:
	return _stowed


## Poof the kart into the world at `at` (ground level), already moving with `velocity`.
## `fallback_safe_position` is where to reset to if it falls before finding safe ground.
func summon(at: Vector3, new_heading: float, velocity: Vector3, fallback_safe_position: Vector3) -> void:
	_stowed = false
	visible = true
	_ball.freeze = false
	# Deferred like stow(), so a stow and summon in the same frame land in the right order.
	_ball_shape.set_deferred("disabled", false)
	_clear_drive_state()
	_ball.global_position = at + Vector3.UP * BALL_RADIUS
	_ball.linear_velocity = velocity
	heading = new_heading
	_visual_up = Vector3.UP
	_safe_position = fallback_safe_position + Vector3.UP * BALL_RADIUS
	_safe_heading = new_heading
	_ball.reset_physics_interpolation()
	_update_visuals(0.0)
	reset_physics_interpolation()
	_camera_rig.snap_to_target()
	_poof.restart()
	if makes_sounds:
		Sfx.play("poof")


func get_velocity() -> Vector3:
	return _ball.linear_velocity


## Where the driver sits, in world space.
func get_seat_position() -> Vector3:
	return _driver.global_position


## The kart's right-hand side, flattened to horizontal.
func get_right() -> Vector3:
	return Vector3(cos(heading), 0.0, -sin(heading))


func get_camera() -> Camera3D:
	return _camera_rig.get_camera()


func is_grounded() -> bool:
	return _grounded


func get_speed() -> float:
	return _ball.linear_velocity.dot(_forward())


func is_boosting() -> bool:
	return _boost_timer > 0.0


## Throw the kart upward (bouncy clouds), keeping its speed along the ground.
func launch(up_speed: float) -> void:
	_ball.linear_velocity.y = maxf(_ball.linear_velocity.y, up_speed)
	if makes_sounds:
		Sfx.play("bounce", randf_range(0.75, 0.85))


## Fell somewhere it can't come back from: reset to safe ground, or vanish if nobody's driving.
func fall_out() -> void:
	if _stowed or _resetting:
		return
	if player_controlled:
		_reset()
	else:
		stow()


## Give the kart a speed boost, e.g. from a mini-turbo or a boost pad.
func boost(duration: float) -> void:
	_boost_timer = maxf(_boost_timer, duration)


func _physics_process(delta: float) -> void:
	_update_engine()
	if _stowed:
		return
	var normal := Vector3.UP
	_grounded = _ground_ray.is_colliding() and _ground_ray.get_collision_normal().y > 0.5
	if _grounded:
		normal = _ground_ray.get_collision_normal()

	var can_drive := _can_drive()
	var from_controller := can_drive and not autopilot
	var throttle := 0.0
	var braking := 0.0
	_steer = 0.0
	if can_drive and autopilot:
		_steer = clampf(autopilot_steer, -1.0, 1.0)
		throttle = clampf(autopilot_throttle, 0.0, 1.0)
	elif from_controller:
		_steer = Input.get_axis("move_right", "move_left")
		throttle = Input.get_action_strength("kart_accelerate")
		braking = Input.get_action_strength("kart_brake")
	if from_controller and (absf(_steer) > 0.3 or throttle > 0.1 or braking > 0.1 or Input.is_action_pressed("kart_drift")):
		_auto_accelerate_armed = true
	if auto_accelerate and _auto_accelerate_armed and braking < 0.1 and from_controller:
		throttle = 1.0

	_update_drift(delta)
	_boost_timer = maxf(_boost_timer - delta, 0.0)
	_steer_heading(delta)
	if _grounded:
		_drive(delta, normal, throttle, braking)

	_update_visuals(delta)
	_update_safe_position(delta)

	if not player_controlled:
		# A parked kart that falls out of the world just waits to be summoned again.
		if _ball.global_position.y < kill_height:
			stow()
	elif not _resetting and (_ball.global_position.y < kill_height
			or (from_controller and Input.is_action_just_pressed("kart_reset"))):
		_reset()


func _can_drive() -> bool:
	return player_controlled and not _resetting and not controls_locked


func _clear_drive_state() -> void:
	_drifting = false
	_drift_charge = 0.0
	_boost_timer = 0.0
	_auto_accelerate_armed = false


func _forward() -> Vector3:
	return Vector3(-sin(heading), 0.0, -cos(heading))


func _steer_heading(delta: float) -> void:
	var amount := _steer
	if _drifting:
		amount = _drift_direction * remap(_steer * _drift_direction, -1.0, 1.0, drift_turn_min, drift_turn_max)
	var forward_speed := get_speed()
	var speed_factor := clampf(absf(forward_speed) / full_turn_speed, 0.0, 1.0) * signf(forward_speed)
	var turn := amount * turn_rate * speed_factor
	if not _grounded:
		turn *= air_control
	heading = wrapf(heading + turn * delta, -PI, PI)


func _drive(delta: float, normal: Vector3, throttle: float, braking: float) -> void:
	var forward := (_forward() - normal * _forward().dot(normal)).normalized()
	var velocity := _ball.linear_velocity
	var up_speed := velocity.dot(normal)
	var planar := velocity - normal * up_speed

	# Swing the motion round toward where the kart points, keeping its speed.
	# Low grip (drifting) lets the kart slide sideways through the turn.
	var forward_speed := planar.dot(forward)
	var lateral := (planar - forward * forward_speed) * exp(-(drift_grip if _drifting else grip) * delta)
	forward_speed = signf(forward_speed) * sqrt(maxf(planar.length_squared() - lateral.length_squared(), 0.0))

	var top_speed := max_speed * (boost_speed_multiplier if is_boosting() else 1.0)
	if not player_controlled:
		forward_speed = move_toward(forward_speed, 0.0, parked_deceleration * delta)
	elif is_boosting():
		forward_speed = move_toward(forward_speed, top_speed, boost_acceleration * delta)
	elif braking > 0.1:
		if forward_speed > 0.5:
			forward_speed = move_toward(forward_speed, 0.0, brake_deceleration * braking * delta)
		else:
			forward_speed = move_toward(forward_speed, -max_reverse_speed * braking, reverse_acceleration * delta)
	elif throttle > 0.05:
		var target := top_speed * throttle
		var rate := acceleration if forward_speed < target else coast_deceleration
		forward_speed = move_toward(forward_speed, target, rate * delta)
	else:
		forward_speed = move_toward(forward_speed, 0.0, coast_deceleration * delta)

	_ball.linear_velocity = forward * forward_speed + lateral + normal * up_speed


## Hold drift while steering to slide; the longer the drift, the bigger the boost on release.
func _update_drift(delta: float) -> void:
	var wants_drift := autopilot_drift if autopilot else Input.is_action_pressed("kart_drift")
	var held := wants_drift and _can_drive()
	var speed := get_speed()
	if not _drifting:
		if held and _grounded and absf(_steer) > 0.3 and speed > drift_min_speed:
			_drifting = true
			_drift_direction = signf(_steer)
			_drift_charge = 0.0
			_hop()
	elif not held or speed < drift_min_speed * 0.6:
		_end_drift()
	elif _grounded:
		_drift_charge += delta

	var level := _drift_level()
	if makes_sounds and level > _last_drift_level:
		Sfx.play("drift_ding", 1.0 if level == 1 else 1.26)
	_last_drift_level = level
	for sparks in _sparks:
		sparks.emitting = _drifting and _grounded
	if _drifting:
		(_sparks[0].process_material as ParticleProcessMaterial).color = SPARK_COLORS[level]


func _drift_level() -> int:
	if not _drifting:
		return 0
	if _drift_charge >= drift_charge_level_2:
		return 2
	if _drift_charge >= drift_charge_level_1:
		return 1
	return 0


func _end_drift() -> void:
	if makes_sounds and _drift_level() > 0:
		Sfx.play("boost")
	match _drift_level():
		1: boost(boost_time_level_1)
		2: boost(boost_time_level_2)
	_drifting = false
	_drift_charge = 0.0


func _update_visuals(delta: float) -> void:
	global_position = _ball.global_position - Vector3.UP * BALL_RADIUS

	# Line the kart up with the ground (or level out in the air).
	var target_up := _ground_ray.get_collision_normal() if _grounded else Vector3.UP
	_visual_up = _visual_up.lerp(target_up, 1.0 - exp(-10.0 * delta)).normalized()
	var back := -_forward()
	var right := _visual_up.cross(back).normalized()
	_model.global_basis = Basis(right, _visual_up, right.cross(_visual_up))

	# Lean outward in turns and swing the tail out while drifting.
	var speed := get_speed()
	var speed_ratio := clampf(absf(speed) / max_speed, 0.0, 1.0)
	var drift_yaw := _drift_direction * 0.35 if _drifting else 0.0
	var lean := -_steer * 0.1 * speed_ratio
	var smoothing := 1.0 - exp(-10.0 * delta)
	_body.rotation.y = lerp_angle(_body.rotation.y, drift_yaw, smoothing)
	_body.rotation.z = lerp_angle(_body.rotation.z, lean, smoothing)

	for wheel in _front_wheels:
		wheel.rotation.y = lerp_angle(wheel.rotation.y, _steer * 0.45, smoothing)
	for i in _wheel_spinners.size():
		_wheel_spinners[i].rotation.x -= speed / _wheel_radii[i] * delta

	_boost_flame.visible = is_boosting()
	if is_boosting():
		_boost_flame.scale = Vector3(1.0, 1.0, randf_range(0.8, 1.4))

	_update_shadow()


func _update_shadow() -> void:
	if not _shadow_ray.is_colliding():
		_blob_shadow.visible = false
		return
	var hit := _shadow_ray.get_collision_point()
	var shrink := clampf(1.0 - (_ball.global_position.y - BALL_RADIUS - hit.y) * 0.04, 0.5, 1.0)
	_blob_shadow.visible = true
	_blob_shadow.global_transform = Transform3D(
		Basis(Vector3.UP, heading).scaled(Vector3(shrink, 1.0, shrink)), hit)


## A little visual hop when a drift starts.
func _hop() -> void:
	if _hop_tween:
		_hop_tween.kill()
	_body.position.y = 0.0
	_hop_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_hop_tween.tween_property(_body, "position:y", 0.3, 0.1).set_ease(Tween.EASE_OUT)
	_hop_tween.tween_property(_body, "position:y", 0.0, 0.12).set_ease(Tween.EASE_IN)


## Remember a spot to reset to: on flat ground, with ground all around and ahead of the kart.
func _update_safe_position(delta: float) -> void:
	_safe_check_timer -= delta
	if not _grounded or _resetting or _safe_check_timer > 0.0:
		return
	_safe_check_timer = 0.25
	if _ground_ray.get_collision_normal().y < 0.9:
		return

	var space := get_world_3d().direct_space_state
	var r := 1.5
	var ahead := _forward() * 5.0
	for offset: Vector3 in [Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r), ahead]:
		var from := _ball.global_position + offset
		var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.5, 1)
		if space.intersect_ray(query).is_empty():
			return
	_safe_position = _ball.global_position
	_safe_heading = heading


## Move the kart to `at` (ground level) facing `new_heading`, stopped. Used for resets and to
## put a stuck AI racer back on the track.
func place(at: Vector3, new_heading: float) -> void:
	_clear_drive_state()
	_ball.global_position = at + Vector3.UP * (BALL_RADIUS + 0.2)
	_ball.linear_velocity = Vector3.ZERO
	heading = new_heading
	_visual_up = Vector3.UP
	_ball.reset_physics_interpolation()
	_update_visuals(0.0)
	reset_physics_interpolation()
	_camera_rig.snap_to_target()


func _reset() -> void:
	# The screen fade is only for the player; a self-driving kart just pops back.
	if autopilot:
		_teleport_to_safe_position()
		_poof.restart()
		return
	_resetting = true
	if makes_sounds:
		Sfx.play("fall")
	await ScreenFader.fade_through(_teleport_to_safe_position)
	_resetting = false


func _teleport_to_safe_position() -> void:
	_clear_drive_state()
	if makes_sounds and not autopilot:
		Sfx.play("pop")
	_ball.global_position = _safe_position + Vector3.UP * 0.2
	_ball.linear_velocity = Vector3.ZERO
	heading = _safe_heading
	_visual_up = Vector3.UP
	_ball.reset_physics_interpolation()
	_update_visuals(0.0)
	reset_physics_interpolation()
	_camera_rig.snap_to_target()


## The engine hums while Pip drives: higher as the kart speeds up, a bit higher in the air
## and when boosting, and off when parked or put away.
func _update_engine() -> void:
	if not _engine:
		return
	var running := makes_sounds and player_controlled and not _stowed
	if not running:
		if _engine.playing:
			_engine.stop()
		return
	if not _engine.playing:
		_engine.pitch_scale = engine_pitch_idle
		_engine.play()
	var speed_share := clampf(absf(get_speed()) / max_speed, 0.0, 1.4)
	var pitch := lerpf(engine_pitch_idle, engine_pitch_top, speed_share)
	if is_boosting():
		pitch += 0.15
	if not _grounded:
		pitch += 0.1
	_engine.pitch_scale = lerpf(_engine.pitch_scale, pitch, 0.12)
	_engine.volume_db = engine_volume_db + linear_to_db(0.55 + 0.45 * minf(speed_share, 1.0))
