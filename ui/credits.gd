extends Node3D
## The credits after the finale race: Pip and the racers drive past in a parade through the
## crystal cave while "Made by Silas" comes up. Ends on its own, or with A after a moment, and
## takes Pip back to where the race started.

## The song for the credits.
@export var music: AudioStream
## Seconds before it ends on its own.
@export var duration := 18.0
## Seconds before A (or jump) can end it early.
@export var min_time := 4.0
## How fast the parade drives (m/s).
@export var parade_speed := 8.0
## Gap between karts in the parade (meters).
@export var parade_gap := 7.0
## Where the camera sits, relative to the middle of the parade.
@export var camera_offset := Vector3(2.0, 3.5, 15.0)

@onready var _line: Path3D = $ParadeLine
@onready var _camera: Camera3D = $Camera3D
@onready var _title: Label = $Text/Title

var _time := 0.0
var _racers: Array[AiRacer] = []
var _leaving := false


func _ready() -> void:
	Music.play(music)
	_title.modulate.a = 0.0
	for node in $Parade.get_children():
		_racers.append(node as AiRacer)
	_start_parade.call_deferred()


func _start_parade() -> void:
	# Drive along +X, one behind the other.
	for i in _racers.size():
		var racer := _racers[i]
		racer.autopilot.line = _line
		racer.autopilot.target_speed = parade_speed
		racer.autopilot.weave_amount = 0.6
		racer.kart.place(Vector3(-i * parade_gap, 0.0, racer.lane), -PI / 2.0)
	# The karts each bring a camera along; this one films the parade.
	_camera.make_current()
	_place_camera(1.0)
	_camera.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_time += delta
	_place_camera(1.0 - exp(-2.0 * delta))
	_title.modulate.a = clampf((_time - 1.5) / 1.5, 0.0, 1.0)
	var pressed := Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("kart_accelerate")
	if (_time >= min_time and pressed) or _time >= duration:
		_leave()


## Middle of the parade.
func parade_center() -> Vector3:
	var sum := Vector3.ZERO
	for racer in _racers:
		sum += racer.kart.global_position
	return sum / maxf(_racers.size(), 1)


func _place_camera(weight: float) -> void:
	if _racers.is_empty() or _racers[0].kart == null:
		return
	var center := parade_center()
	var target := Vector3(center.x, 0.0, 0.0) + camera_offset
	_camera.global_position = _camera.global_position.lerp(target, weight)
	_camera.look_at(Vector3(_camera.global_position.x - camera_offset.x, 1.2, 0.0))


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	Travel.finish_race()
