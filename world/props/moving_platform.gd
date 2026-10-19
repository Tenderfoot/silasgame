@tool
class_name MovingPlatform
extends AnimatableBody3D
## A block that glides back and forth (or up and down) between where it's placed and
## `travel` away, easing at each end. Pip rides along when he stands on it.
## The node's origin is the middle of the block's top, so place it at standing height.

@export var size := Vector3(4.0, 1.0, 4.0):
	set(value):
		size = value
		_rebuild()
## How far it goes from where it's placed, and back.
@export var travel := Vector3(0.0, 0.0, 10.0)
## Seconds for a whole there-and-back trip.
@export var period := 8.0
## Where in the trip it starts (0 to 1), so neighbouring platforms don't move together.
@export_range(0.0, 1.0) var phase := 0.0
@export var color := Color(0.95, 0.55, 0.2):
	set(value):
		color = value
		_rebuild()

var _start := Vector3.ZERO
var _time := 0.0


func _ready() -> void:
	sync_to_physics = true
	_start = position
	_time = phase * period
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	position = _start + travel * (0.5 - 0.5 * cos(TAU * _time / period))


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		if child.has_meta("generated"):
			remove_child(child)
			child.queue_free()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = -size.y / 2.0
	_add_generated(shape)
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.position.y = -size.y / 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	mesh.material_override = material
	_add_generated(mesh)
	# A lighter stripe round the top edge, so the platform reads clearly against the ground.
	var rim := MeshInstance3D.new()
	var rim_mesh := BoxMesh.new()
	rim_mesh.size = Vector3(size.x + 0.1, 0.2, size.z + 0.1)
	rim.mesh = rim_mesh
	rim.position.y = -0.1
	var rim_material := StandardMaterial3D.new()
	rim_material.albedo_color = color.lightened(0.45)
	rim.material_override = rim_material
	_add_generated(rim)


func _add_generated(node: Node) -> void:
	node.set_meta("generated", true)
	add_child(node)
