class_name PlayerCamera
extends Node3D
## Third-person camera that trails behind its parent like it's on a leash.
## The right stick can orbit it, but it never needs to be touched.

@export_group("Framing")
## How far above the target's feet the camera aims.
@export var target_height := 1.3
@export var default_pitch_degrees := -18.0
@export var min_pitch_degrees := -65.0
@export var max_pitch_degrees := 10.0

@export_group("Manual Control")
## Orbit speed in radians per second at full stick.
@export var yaw_speed := 2.8
@export var pitch_speed := 1.8
## Seconds after the last right-stick input before pitch drifts back to default.
@export var manual_control_delay := 1.5
## Radians per second that pitch returns to default.
@export var pitch_return_speed := 0.8

@export_group("Following")
## Higher is tighter. Horizontal follow is tight; vertical is loose so jumps don't jerk the view.
@export var follow_sharpness := 12.0
@export var vertical_follow_sharpness := 5.0
## 0 = camera never swings on its own, 1 = full leash. Sideways movement swings it around.
@export_range(0.0, 1.0) var auto_follow_strength := 0.5

@onready var _pitch_pivot: Node3D = $Pitch
@onready var _spring_arm: SpringArm3D = $Pitch/SpringArm3D

var _target: Node3D
var _yaw := 0.0
var _pitch := 0.0
var _time_since_manual := INF


func _ready() -> void:
	_target = get_parent()
	if _target is CollisionObject3D:
		_spring_arm.add_excluded_object(_target.get_rid())
	_pitch = deg_to_rad(default_pitch_degrees)
	snap_to_target()


## Jump straight to the target with no smoothing, e.g. after a respawn.
func snap_to_target() -> void:
	global_position = _target_point()
	_apply_rotation()
	reset_physics_interpolation()


## Swing straight round behind a character facing `yaw` and snap there.
func look_along(yaw: float) -> void:
	_yaw = yaw
	_pitch = deg_to_rad(default_pitch_degrees)
	snap_to_target()


func get_camera() -> Camera3D:
	return $Pitch/SpringArm3D/Camera3D


func _physics_process(delta: float) -> void:
	var look := Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	if look != Vector2.ZERO:
		_time_since_manual = 0.0
		_yaw -= look.x * yaw_speed * delta
		_pitch -= look.y * pitch_speed * delta
	else:
		_time_since_manual += delta

	var previous := global_position
	var goal := _target_point()
	var h := 1.0 - exp(-follow_sharpness * delta)
	var v := 1.0 - exp(-vertical_follow_sharpness * delta)
	global_position = Vector3(
		lerpf(previous.x, goal.x, h),
		lerpf(previous.y, goal.y, v),
		lerpf(previous.z, goal.z, h))

	_trail(previous)

	if _time_since_manual > manual_control_delay:
		_pitch = move_toward(_pitch, deg_to_rad(default_pitch_degrees), pitch_return_speed * delta)
	_pitch = clampf(_pitch, deg_to_rad(min_pitch_degrees), deg_to_rad(max_pitch_degrees))
	_yaw = wrapf(_yaw, -PI, PI)
	_apply_rotation()


## Swing the yaw toward where the camera "was dragged" by the target moving.
func _trail(previous_pivot: Vector3) -> void:
	var length := _spring_arm.spring_length
	var old_camera := previous_pivot + Vector3(sin(_yaw), 0.0, cos(_yaw)) * length
	var offset := old_camera - global_position
	offset.y = 0.0
	if offset.length_squared() < 0.01:
		return
	var dragged_yaw := atan2(offset.x, offset.z)
	_yaw += angle_difference(_yaw, dragged_yaw) * auto_follow_strength


func _target_point() -> Vector3:
	return _target.global_position + Vector3.UP * target_height


func _apply_rotation() -> void:
	rotation = Vector3(0.0, _yaw, 0.0)
	_pitch_pivot.rotation = Vector3(_pitch, 0.0, 0.0)
