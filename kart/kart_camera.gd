class_name KartCamera
extends Node3D
## Chase camera that sits behind the kart and widens its view with speed.

@export_group("Framing")
## How far above the kart the camera aims.
@export var target_height := 1.2
@export var pitch_degrees := -12.0

@export_group("Following")
@export var follow_sharpness := 14.0
@export var vertical_follow_sharpness := 6.0
## How quickly the camera swings round behind the kart when it turns.
@export var yaw_sharpness := 5.0

@export_group("Field of View")
@export var base_fov := 70.0
@export var top_speed_fov := 82.0
@export var boost_fov := 90.0
@export var fov_sharpness := 4.0

@onready var _pitch_pivot: Node3D = $Pitch
@onready var _spring_arm: SpringArm3D = $Pitch/SpringArm3D
@onready var _camera: Camera3D = $Pitch/SpringArm3D/Camera3D

var _kart: Kart
var _yaw := 0.0


func _ready() -> void:
	_kart = get_parent()
	_spring_arm.add_excluded_object(_kart.get_node("Ball").get_rid())
	_pitch_pivot.rotation.x = deg_to_rad(pitch_degrees)
	_camera.fov = base_fov
	snap_to_target.call_deferred()


## Jump straight behind the kart with no smoothing, e.g. after a reset.
func snap_to_target() -> void:
	global_position = _target_point()
	_yaw = _kart.heading
	rotation = Vector3(0.0, _yaw, 0.0)
	reset_physics_interpolation()


func get_camera() -> Camera3D:
	return _camera


func _physics_process(delta: float) -> void:
	var previous := global_position
	var goal := _target_point()
	var h := 1.0 - exp(-follow_sharpness * delta)
	var v := 1.0 - exp(-vertical_follow_sharpness * delta)
	global_position = Vector3(
		lerpf(previous.x, goal.x, h),
		lerpf(previous.y, goal.y, v),
		lerpf(previous.z, goal.z, h))

	_yaw = lerp_angle(_yaw, _kart.heading, 1.0 - exp(-yaw_sharpness * delta))
	rotation = Vector3(0.0, _yaw, 0.0)

	var speed_ratio := clampf(absf(_kart.get_speed()) / _kart.max_speed, 0.0, 1.0)
	var target_fov := boost_fov if _kart.is_boosting() else lerpf(base_fov, top_speed_fov, speed_ratio)
	_camera.fov = lerpf(_camera.fov, target_fov, 1.0 - exp(-fov_sharpness * delta))


func _target_point() -> Vector3:
	return _kart.global_position + Vector3.UP * target_height
