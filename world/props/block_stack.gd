@tool
class_name BlockStack
extends StaticBody3D
## A stack of giant toy blocks. The top block shows how many blocks are in the stack, so a
## row of stacks counts up as Pip climbs. The node's origin is the bottom of the stack.

@export_range(1, 12) var count := 3:
	set(value):
		count = value
		_rebuild()
@export var block_size := 2.0:
	set(value):
		block_size = value
		_rebuild()
## Which color the bottom block starts with, so neighbouring stacks don't all match.
@export_range(0, 3) var first_color := 0:
	set(value):
		first_color = value
		_rebuild()

const COLORS: Array[Color] = [
	Color(0.92, 0.3, 0.28), Color(0.98, 0.8, 0.25), Color(0.3, 0.55, 0.92), Color(0.38, 0.75, 0.35),
]

static var _materials: Array[StandardMaterial3D] = []


func _ready() -> void:
	_rebuild()


func get_top_height() -> float:
	return count * block_size


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		if child.has_meta("generated"):
			remove_child(child)
			child.queue_free()

	if _materials.is_empty():
		for color in COLORS:
			var material := StandardMaterial3D.new()
			material.albedo_color = color
			material.roughness = 0.6
			_materials.append(material)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(block_size, block_size * count, block_size)
	shape.shape = box
	shape.position.y = block_size * count / 2.0
	_add_generated(shape)

	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * block_size * 0.98
	for i in count:
		var block := MeshInstance3D.new()
		block.mesh = mesh
		block.material_override = _materials[(first_color + i) % _materials.size()]
		block.position.y = block_size * (i + 0.5)
		# A small twist on every other block so it looks stacked by hand.
		block.rotation.y = 0.08 if i % 2 == 1 else 0.0
		_add_generated(block)

	var top_y := block_size * (count - 0.5)
	for side in 4:
		var label := Label3D.new()
		label.text = str(count)
		label.font_size = 160
		label.outline_size = 24
		label.pixel_size = block_size / 300.0
		label.modulate = Color.WHITE
		label.outline_modulate = Color(0.15, 0.15, 0.2)
		var angle := side * PI / 2.0
		var out := Vector3(sin(angle), 0.0, cos(angle))
		label.position = Vector3(0.0, top_y, 0.0) + out * (block_size * 0.5 + 0.01)
		label.rotation.y = angle
		_add_generated(label)


func _add_generated(node: Node) -> void:
	node.set_meta("generated", true)
	add_child(node)
