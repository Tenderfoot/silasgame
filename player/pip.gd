class_name Pip
extends Node3D
## Pip and his kart together. One button (X / E) switches between walking and driving:
## on foot it hops into the kart if it's close, or poofs the kart in underneath him;
## in the kart it hops him out to the side and leaves the kart parked.
## Owns the real camera and blends it between the on-foot and kart camera rigs.

enum Mode { ON_FOOT, DRIVING }

## Hop into the parked kart instead of summoning it when it's this close (meters).
@export var hop_in_range := 4.0
@export var hop_in_time := 0.25
@export var hop_in_arc_height := 1.0
## How far to the side Pip lands when hopping out.
@export var hop_out_side_distance := 1.5
@export var hop_out_up_speed := 7.0
## Share of the kart's speed Pip keeps when hopping out.
@export_range(0.0, 1.0) var hop_out_momentum := 0.6
@export var camera_blend_time := 0.3
## Races: start in the kart and stay in it (the hop button does nothing).
@export var stay_in_kart := false

const KART_CLEARANCE := Vector3(1.2, 1.0, 2.0)
const PIP_CLEARANCE_RADIUS := 0.35
const PIP_CLEARANCE_HEIGHT := 1.2

var mode := Mode.ON_FOOT

@onready var player: Player = $Player
@onready var kart: Kart = $Kart
@onready var _camera: Camera3D = $Camera3D

var _switching := false
var _blend_from := Transform3D.IDENTITY
var _blend_from_fov := 70.0
var _blend_progress := 1.0


func _ready() -> void:
	kart.stow()
	_camera.make_current()
	if stay_in_kart:
		start_driving_at(player.global_position, global_rotation.y)


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("kart_toggle") and not _switching and not stay_in_kart:
		if mode == Mode.ON_FOOT:
			_try_enter_kart()
		else:
			_exit_kart()
	_update_camera(delta)


## Put Pip straight into his kart at `at` (ground level), facing `yaw`, with no hop or camera blend.
## Used when arriving from a race, and at the start of one.
func start_driving_at(at: Vector3, yaw: float) -> void:
	player.global_position = at
	player.reset_physics_interpolation()
	kart.summon(at, yaw, Vector3.ZERO, at)
	_start_driving()
	_blend_progress = 1.0
	_update_camera(0.0)


## Put Pip on foot at `at` (ground level), facing `yaw`, with his kart stowed. Used when
## stepping out of the elevator.
func start_walking_at(at: Vector3, yaw: float) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.get_node("Model").rotation.y = yaw
	player.get_node("CameraRig").look_along(yaw)
	player.reset_physics_interpolation()
	_blend_progress = 1.0
	_update_camera(0.0)


func _try_enter_kart() -> void:
	if player.is_respawning():
		return
	var kart_is_near := not kart.is_stowed() \
		and kart.global_position.distance_to(player.global_position) <= hop_in_range
	if kart_is_near:
		_hop_into_parked_kart()
		return

	var yaw := player.get_facing_yaw()
	if not _kart_fits_at(player.global_position, yaw):
		player.wobble()
		return
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var velocity := player.velocity
	var carried := forward * maxf(velocity.dot(forward), 0.0) + Vector3.UP * velocity.y
	kart.summon(player.global_position, yaw, carried, player.get_safe_position())
	_start_driving()


func _hop_into_parked_kart() -> void:
	_switching = true
	player.set_active(false)
	player.visible = true
	var start := player.global_position
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(t: float) -> void:
		var seat := kart.get_seat_position()
		var arc := Vector3.UP * hop_in_arc_height * sin(t * PI)
		player.global_position = start.lerp(seat, t) + arc, 0.0, 1.0, hop_in_time)
	await tween.finished
	_switching = false
	_start_driving()


func _start_driving() -> void:
	player.set_active(false)
	kart.player_controlled = true
	mode = Mode.DRIVING
	_start_camera_blend()


func _exit_kart() -> void:
	var right := kart.get_right()
	var spots: Array[Vector3] = [
		kart.global_position + right * hop_out_side_distance,
		kart.global_position - right * hop_out_side_distance,
		kart.global_position + Vector3.UP * 1.6,
	]
	var landing := spots[-1]
	for spot in spots:
		if _pip_fits_at(spot):
			landing = spot
			break

	var kart_velocity := kart.get_velocity()
	var launch := Vector3(kart_velocity.x, 0.0, kart_velocity.z) * hop_out_momentum
	launch.y = hop_out_up_speed

	kart.player_controlled = false
	player.set_active(true)
	player.place_and_launch(landing, launch, kart.heading)
	mode = Mode.ON_FOOT
	_start_camera_blend()


func _kart_fits_at(feet: Vector3, yaw: float) -> bool:
	var box := BoxShape3D.new()
	box.size = KART_CLEARANCE
	# Lift the box clear of the ground so slopes and bumps don't count as blocked.
	var center := feet + Vector3.UP * (0.4 + KART_CLEARANCE.y * 0.5)
	return _is_clear(box, Transform3D(Basis(Vector3.UP, yaw), center))


func _pip_fits_at(feet: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = PIP_CLEARANCE_RADIUS
	capsule.height = PIP_CLEARANCE_HEIGHT
	var center := feet + Vector3.UP * (0.05 + PIP_CLEARANCE_HEIGHT * 0.5)
	return _is_clear(capsule, Transform3D(Basis.IDENTITY, center))


func _is_clear(shape: Shape3D, at: Transform3D) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = at
	query.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _active_rig_camera() -> Camera3D:
	return kart.get_camera() if mode == Mode.DRIVING else player.get_camera()


func _start_camera_blend() -> void:
	_blend_from = _camera.global_transform
	_blend_from_fov = _camera.fov
	_blend_progress = 0.0


func _update_camera(delta: float) -> void:
	var target := _active_rig_camera()
	_blend_progress = minf(_blend_progress + delta / camera_blend_time, 1.0)
	var weight := smoothstep(0.0, 1.0, _blend_progress)
	_camera.global_transform = _blend_from.interpolate_with(target.global_transform, weight)
	_camera.fov = lerpf(_blend_from_fov, target.fov, weight)
