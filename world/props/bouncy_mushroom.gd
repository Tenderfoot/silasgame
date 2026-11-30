@tool
class_name BouncyMushroom
extends Node3D
## A big spotty cave mushroom. Its cap is bouncy: landing on it throws Pip (or the kart) up high.
## Place it on the ground; `stalk_height` is how high the top of the cap sits.

@export var stalk_height := 1.5:
	set(value):
		stalk_height = value
		_rebuild()
@export var cap_radius := 2.2:
	set(value):
		cap_radius = value
		_rebuild()
@export var cap_color := Color(0.95, 0.35, 0.6):
	set(value):
		cap_color = value
		_rebuild()
@export var pip_bounce_speed := 18.0
@export var kart_bounce_speed := 11.0

const CAP_THICKNESS := 0.7
const STALK_COLOR := Color(0.95, 0.9, 0.8)
const SPOT_COLOR := Color(1.0, 0.97, 0.9)


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		if child.has_meta("generated"):
			remove_child(child)
			child.queue_free()
	var stalk_top := stalk_height - CAP_THICKNESS
	var stalk := CSGCylinder3D.new()
	stalk.radius = cap_radius * 0.3
	stalk.height = stalk_top
	stalk.position.y = stalk_top / 2.0
	stalk.sides = 12
	stalk.use_collision = true
	stalk.material = _material(STALK_COLOR, 0.0)
	_add_generated(stalk)

	var cap := CSGCylinder3D.new()
	cap.radius = cap_radius
	cap.height = CAP_THICKNESS
	cap.position.y = stalk_height - CAP_THICKNESS / 2.0
	cap.sides = 16
	cap.use_collision = true
	cap.material = _material(cap_color, 0.25)
	_add_generated(cap)
	var dome := CSGSphere3D.new()
	dome.radius = cap_radius
	dome.radial_segments = 16
	dome.rings = 8
	dome.scale = Vector3(1.0, 0.25, 1.0)
	dome.position.y = stalk_height
	dome.material = cap.material
	_add_generated(dome)
	for i in 5:
		var angle := TAU * i / 5.0
		var spot := CSGSphere3D.new()
		spot.radius = cap_radius * 0.16
		spot.radial_segments = 8
		spot.rings = 4
		spot.scale = Vector3(1.0, 0.4, 1.0)
		spot.position = Vector3(cos(angle) * cap_radius * 0.6, stalk_height + cap_radius * 0.17, sin(angle) * cap_radius * 0.6)
		spot.material = _material(SPOT_COLOR, 0.1)
		_add_generated(spot)

	var bouncer := Bouncer.new()
	bouncer.size = Vector3(cap_radius * 1.6, 1.2, cap_radius * 1.6)
	bouncer.position.y = stalk_height
	bouncer.pip_bounce_speed = pip_bounce_speed
	bouncer.kart_bounce_speed = kart_bounce_speed
	_add_generated(bouncer)


func _material(color: Color, glow: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color * glow
	return material


func _add_generated(node: Node) -> void:
	node.set_meta("generated", true)
	add_child(node)
