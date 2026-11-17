class_name AiRacer
extends Node3D
## An AI opponent. Spawns a kart here with this racer's driver and paint, plus an Autopilot to
## drive it. The Race sets its speed each frame (that's where the rubber-banding happens).

const KART_SCENE := preload("res://kart/kart.tscn")

@export var racer_name := "Racer"
## The character sitting in the kart.
@export var driver_scene: PackedScene
@export var kart_color := Color(0.3, 0.6, 0.9)
@export_group("Driving")
## Cruising speed before any rubber-banding, in m/s. Pip's kart tops out at 22.
@export var base_speed := 18.0
## Which side of the racing line this racer likes, in meters (+ is right).
@export var lane := 0.0

var kart: Kart
var autopilot: Autopilot


func _ready() -> void:
	kart = KART_SCENE.instantiate()
	kart.makes_sounds = false
	_swap_driver()
	_paint()
	add_child(kart)
	# Only Pip's kart camera is ever used.
	kart.get_node("CameraRig").process_mode = Node.PROCESS_MODE_DISABLED
	kart.autopilot = true

	autopilot = Autopilot.new()
	autopilot.name = "Autopilot"
	autopilot.kart = kart
	autopilot.lane = lane
	autopilot.target_speed = base_speed
	add_child(autopilot)


func _swap_driver() -> void:
	if driver_scene == null:
		return
	var seat: Node3D = kart.get_node("Model/Body/Driver")
	var body := seat.get_parent()
	var driver: Node3D = driver_scene.instantiate()
	driver.transform = seat.transform
	body.remove_child(seat)
	seat.free()
	driver.name = "Driver"
	body.add_child(driver)


func _paint() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = kart_color
	paint.roughness = 0.6
	(kart.get_node("Model/Body/Chassis") as MeshInstance3D).material_override = paint
	(kart.get_node("Model/Body/Rocket") as MeshInstance3D).material_override = paint
