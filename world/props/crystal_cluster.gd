@tool
class_name CrystalCluster
extends Node3D
## A clump of glowing six-sided crystals growing out of the ground (or, flipped upside down,
## hanging from a ceiling). Builds its own crystals; tweak `count`, `height` and `color`.

@export_range(1, 8) var count := 4:
	set(value):
		count = value
		_rebuild()
## Height of the tallest crystal (the others are shorter).
@export var height := 3.0:
	set(value):
		height = value
		_rebuild()
## How far the crystals spread from the middle.
@export var spread := 1.2:
	set(value):
		spread = value
		_rebuild()
@export var color := Color(0.45, 0.85, 1.0):
	set(value):
		color = value
		_rebuild()
## A small light in the middle, so the crystals light up the cave around them.
@export var light_range := 0.0:
	set(value):
		light_range = value
		_rebuild()
## Solid, so Pip and the karts bump into them (off for ones out of reach).
@export var solid := true:
	set(value):
		solid = value
		_rebuild()
## Changes the crystals' sizes and tilts.
@export var seed_value := 1:
	set(value):
		seed_value = value
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		if child.has_meta("generated"):
			remove_child(child)
			child.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color * 0.6
	material.roughness = 0.2
	var body: StaticBody3D
	if solid:
		body = StaticBody3D.new()
		_add_generated(body, self)
	for i in count:
		var tall := height * (1.0 if i == 0 else rng.randf_range(0.45, 0.8))
		var width := tall * rng.randf_range(0.16, 0.22)
		var angle := TAU * i / count + rng.randf_range(-0.3, 0.3)
		var out := 0.0 if i == 0 else spread * rng.randf_range(0.6, 1.0)
		var holder := Node3D.new()
		holder.position = Vector3(cos(angle) * out, 0.0, sin(angle) * out)
		holder.rotation = Vector3(sin(angle) * 0.35 * minf(out, 1.0), rng.randf() * TAU, -cos(angle) * 0.35 * minf(out, 1.0))
		_add_generated(holder, self)
		# A six-sided column with a pointed tip.
		var column := MeshInstance3D.new()
		var column_mesh := CylinderMesh.new()
		column_mesh.top_radius = width
		column_mesh.bottom_radius = width * 0.9
		column_mesh.height = tall * 0.75
		column_mesh.radial_segments = 6
		column_mesh.rings = 1
		column.mesh = column_mesh
		column.position.y = tall * 0.375
		column.material_override = material
		holder.add_child(column)
		var tip := MeshInstance3D.new()
		var tip_mesh := CylinderMesh.new()
		tip_mesh.top_radius = 0.0
		tip_mesh.bottom_radius = width
		tip_mesh.height = tall * 0.25
		tip_mesh.radial_segments = 6
		tip_mesh.rings = 1
		tip.mesh = tip_mesh
		tip.position.y = tall * 0.875
		tip.material_override = material
		holder.add_child(tip)
		if body:
			var shape := CollisionShape3D.new()
			var cylinder := CylinderShape3D.new()
			cylinder.radius = width
			cylinder.height = tall
			shape.shape = cylinder
			shape.transform = holder.transform * Transform3D(Basis.IDENTITY, Vector3(0, tall / 2.0, 0))
			body.add_child(shape)
	if light_range > 0.0:
		var light := OmniLight3D.new()
		light.light_color = color
		light.omni_range = light_range
		light.light_energy = 1.5
		light.position.y = height * 0.6
		_add_generated(light, self)


func _add_generated(node: Node, parent: Node) -> void:
	node.set_meta("generated", true)
	parent.add_child(node)
