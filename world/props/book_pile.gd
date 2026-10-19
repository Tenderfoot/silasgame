@tool
class_name BookPile
extends StaticBody3D
## A pile of giant books lying flat. Piles of 1, 2, 3... books in a row make stairs Pip can
## hop up. The node's origin is the bottom of the pile.

@export_range(1, 12) var count := 1:
	set(value):
		count = value
		_rebuild()
## Book size: width, thickness, depth (meters).
@export var book_size := Vector3(6.0, 1.5, 8.0):
	set(value):
		book_size = value
		_rebuild()
## Changes which colors and twists the books get, so piles don't all look the same.
@export var variety := 0:
	set(value):
		variety = value
		_rebuild()

const COVERS: Array[Color] = [
	Color(0.85, 0.25, 0.3), Color(0.25, 0.5, 0.85), Color(0.95, 0.75, 0.2),
	Color(0.35, 0.7, 0.4), Color(0.7, 0.4, 0.85), Color(1.0, 0.55, 0.25),
]
const PAGES := Color(0.97, 0.95, 0.88)

static var _cover_materials: Array[StandardMaterial3D] = []
static var _page_material: StandardMaterial3D


func _ready() -> void:
	_rebuild()


func get_top_height() -> float:
	return count * book_size.y


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		if child.has_meta("generated"):
			remove_child(child)
			child.queue_free()

	if _cover_materials.is_empty():
		for color in COVERS:
			var material := StandardMaterial3D.new()
			material.albedo_color = color
			material.roughness = 0.7
			_cover_materials.append(material)
		_page_material = StandardMaterial3D.new()
		_page_material.albedo_color = PAGES
		_page_material.roughness = 0.9

	# One collision box for the pile; the books' small twists are just for looks.
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(book_size.x, book_size.y * count, book_size.z)
	shape.shape = box
	shape.position.y = book_size.y * count / 2.0
	_add_generated(shape)

	var cover_mesh := BoxMesh.new()
	cover_mesh.size = book_size
	var pages_mesh := BoxMesh.new()
	# Pages are a white band between the covers, peeking out on every side but the spine (-X).
	pages_mesh.size = Vector3(book_size.x - 0.3, book_size.y * 0.72, book_size.z + 0.04)
	for i in count:
		var noise := sin((variety * 7 + i) * 12.9898) * 43758.5453
		var wiggle := noise - floorf(noise)
		var book := Node3D.new()
		book.position = Vector3(0.0, book_size.y * (i + 0.5), 0.0)
		book.rotation.y = (wiggle - 0.5) * 0.12
		_add_generated(book)
		var cover := MeshInstance3D.new()
		cover.mesh = cover_mesh
		cover.material_override = _cover_materials[(variety + i * 2) % _cover_materials.size()]
		book.add_child(cover)
		var pages := MeshInstance3D.new()
		pages.mesh = pages_mesh
		pages.material_override = _page_material
		pages.position.x = 0.17
		book.add_child(pages)


func _add_generated(node: Node) -> void:
	node.set_meta("generated", true)
	add_child(node)
