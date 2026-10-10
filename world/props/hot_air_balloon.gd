class_name HotAirBalloon
extends StaticBody3D
## A hot-air balloon hanging in the sky. Stand on the basket; the balloon above sways gently.
## The node's origin is the top of the basket, so place it at standing height.

@export var envelope_color := Color(0.95, 0.35, 0.3):
	set(value):
		envelope_color = value
		_paint()
@export var stripe_color := Color(1.0, 0.85, 0.3):
	set(value):
		stripe_color = value
		_paint()

@onready var _top: Node3D = $Top

var _time := 0.0
var _phase := 0.0


func _ready() -> void:
	_phase = fmod(global_position.x * 0.37 + global_position.z * 0.21, TAU)
	_paint()


func _physics_process(delta: float) -> void:
	_time += delta
	_top.rotation = Vector3(sin(_time * 0.7 + _phase) * 0.05, 0.0, cos(_time * 0.5 + _phase) * 0.05)


func _paint() -> void:
	if not is_node_ready():
		return
	for part: Array in [["Top/Envelope", envelope_color], ["Top/Stripe", stripe_color]]:
		var material := StandardMaterial3D.new()
		material.albedo_color = part[1]
		material.roughness = 0.8
		(get_node(part[0]) as MeshInstance3D).material_override = material
