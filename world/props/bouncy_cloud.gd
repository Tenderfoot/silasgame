@tool
class_name BouncyCloud
extends Area3D
## A pink puffy cloud that throws Pip, or his kart, high into the air. It sits on the ground:
## walk or drive into it. Pink means bouncy; plain white clouds are just clouds.

## The cloud's footprint in meters (width, depth).
@export var size := Vector2(3.0, 3.0):
	set(value):
		size = value
		_rebuild()
@export var pip_bounce_speed := 18.0
@export var kart_bounce_speed := 11.0

const PUFF_COLOR := Color(1.0, 0.72, 0.88)
const ZONE_HEIGHT := 1.4

static var _material: StandardMaterial3D

var _puffs: Node3D
var _wobble_tween: Tween


func _ready() -> void:
	collision_layer = 0
	collision_mask = 6
	monitorable = false
	_rebuild()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).bounce(pip_bounce_speed)
	elif body.get_parent() is Kart:
		(body.get_parent() as Kart).launch(kart_bounce_speed)
	else:
		return
	if _wobble_tween:
		_wobble_tween.kill()
	_puffs.scale = Vector3(1.15, 0.5, 1.15)
	_wobble_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_wobble_tween.tween_property(_puffs, "scale", Vector3.ONE, 0.5) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		if child.has_meta("generated"):
			remove_child(child)
			child.queue_free()

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, ZONE_HEIGHT, size.y)
	shape.shape = box
	shape.position.y = ZONE_HEIGHT / 2.0
	_add_generated(shape)

	if _material == null:
		_material = StandardMaterial3D.new()
		_material.albedo_color = PUFF_COLOR
		_material.emission_enabled = true
		_material.emission = PUFF_COLOR * 0.25
		_material.roughness = 1.0
	_puffs = Node3D.new()
	_add_generated(_puffs)
	var across := maxi(1, roundi(size.x / 1.5))
	var deep := maxi(1, roundi(size.y / 1.5))
	var puff_size := minf(size.x / across, size.y / deep) * 0.85
	for i in across:
		for j in deep:
			var puff := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = puff_size
			sphere.height = puff_size * 1.2
			sphere.radial_segments = 12
			sphere.rings = 6
			puff.mesh = sphere
			puff.material_override = _material
			var wiggle := sin(i * 12.9898 + j * 78.233) * 0.5 + 0.5
			puff.position = Vector3(
				(i + 0.5) / across * size.x - size.x / 2.0,
				0.2 + wiggle * 0.25,
				(j + 0.5) / deep * size.y - size.y / 2.0)
			_puffs.add_child(puff)


func _add_generated(node: Node) -> void:
	node.set_meta("generated", true)
	add_child(node)
