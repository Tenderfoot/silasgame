@tool
class_name ToySpring
extends Node3D
## A giant rainbow slinky standing on the floor. Walk or drive into it to be thrown high
## into the air, like a pink bouncy cloud.

@export var pip_bounce_speed := 20.0:
	set(value):
		pip_bounce_speed = value
		_apply()
@export var kart_bounce_speed := 11.0:
	set(value):
		kart_bounce_speed = value
		_apply()

const COIL_COLORS: Array[Color] = [
	Color(0.95, 0.3, 0.3), Color(1.0, 0.6, 0.2), Color(1.0, 0.88, 0.25),
	Color(0.4, 0.82, 0.35), Color(0.3, 0.6, 0.95), Color(0.65, 0.4, 0.9),
]

@onready var _coils: Node3D = $Coils
@onready var _bouncer: Bouncer = $Bouncer

var _wobble_tween: Tween


func _ready() -> void:
	for i in _coils.get_child_count():
		var material := StandardMaterial3D.new()
		material.albedo_color = COIL_COLORS[i % COIL_COLORS.size()]
		material.roughness = 0.35
		material.metallic = 0.3
		(_coils.get_child(i) as MeshInstance3D).material_override = material
	_apply()
	if not Engine.is_editor_hint():
		_bouncer.bounced.connect(_boing)


func _apply() -> void:
	if not is_node_ready():
		return
	_bouncer.pip_bounce_speed = pip_bounce_speed
	_bouncer.kart_bounce_speed = kart_bounce_speed


func _boing() -> void:
	if _wobble_tween:
		_wobble_tween.kill()
	_coils.scale = Vector3(1.15, 0.4, 1.15)
	_wobble_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_wobble_tween.tween_property(_coils, "scale", Vector3.ONE, 0.6) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
