@tool
class_name ToyTrain
extends Node3D
## A toy train that chugs round and round a track laid along `path`. Pip can hop on the flat
## cars and ride. It's a polite train: it waits while Pip (or his kart) is on the track in front.
## It also lays its own track (rails and sleepers) along the path.
## Keep this node at the origin; the train and track are placed in world space from the path.

@export var path: Path3D:
	set(value):
		path = value
		_rebuild()
## Meters per second. Slow enough to hop on and off.
@export var speed := 4.0
## How quickly it slows down for Pip and gets going again (m/s per second).
@export var braking := 8.0
## Flat cars pulled behind the engine.
@export_range(0, 6) var car_count := 3:
	set(value):
		car_count = value
		_rebuild()
## Distance between the middles of neighbouring cars.
@export var car_spacing := 5.0:
	set(value):
		car_spacing = value
		_rebuild()
## Where the engine starts, in meters along the path.
@export var start_offset := 0.0:
	set(value):
		start_offset = value
		_rebuild()

## Paint for the flat cars, in turn.
@export var car_colors: Array[Color] = [
	Color(0.95, 0.75, 0.2), Color(0.3, 0.6, 0.95), Color(0.4, 0.78, 0.38), Color(0.75, 0.45, 0.9),
]:
	set(value):
		car_colors = value
		_rebuild()
@export var engine_color := Color(0.88, 0.22, 0.2):
	set(value):
		engine_color = value
		_rebuild()

const DARK := Color(0.18, 0.18, 0.22)
const WOOD := Color(0.55, 0.35, 0.2)
const RAIL := Color(0.62, 0.62, 0.68)
const DECK_HEIGHT := 1.2
const WHEEL_RADIUS := 0.45
const GAUGE := 2.0

var offset := 0.0

var _cars: Array[AnimatableBody3D] = []
var _bumper: Area3D
var _current_speed := 0.0
var _wheels: Array[Node3D] = []


func _ready() -> void:
	_rebuild()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or path == null or _cars.is_empty():
		return
	var target := 0.0 if _is_blocked() else speed
	_current_speed = move_toward(_current_speed, target, braking * delta)
	offset = fmod(offset + _current_speed * delta, path.curve.get_baked_length())
	_place_cars()
	for wheel in _wheels:
		wheel.rotation.x -= _current_speed * delta / WHEEL_RADIUS


## Where car `index` (0 is the engine) is now, in world space.
func get_car(index: int) -> AnimatableBody3D:
	return _cars[index]


func get_current_speed() -> float:
	return _current_speed


## Someone in the way: Pip on foot, or a kart he's driving (an empty kart just gets nudged).
func _is_blocked() -> bool:
	for body in _bumper.get_overlapping_bodies():
		if body is Player:
			return true
		var kart := body.get_parent() as Kart
		if kart and kart.player_controlled:
			return true
	return false


func _place_cars() -> void:
	var length := path.curve.get_baked_length()
	for i in _cars.size():
		var at := fposmod(offset - i * car_spacing, length)
		var frame := path.curve.sample_baked_with_rotation(at, true)
		_cars[i].global_transform = path.global_transform * Transform3D(frame.basis.orthonormalized(), frame.origin)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		if child.has_meta("generated"):
			remove_child(child)
			child.queue_free()
	_cars.clear()
	_wheels.clear()
	if path == null or path.curve == null:
		return
	offset = start_offset
	_current_speed = speed
	_build_track()
	_cars.append(_build_engine())
	for i in car_count:
		_cars.append(_build_flat_car(car_colors[i % maxi(car_colors.size(), 1)] if not car_colors.is_empty() else Color.WHITE))
	_place_cars()


func _build_track() -> void:
	for side: float in [-GAUGE / 2.0, GAUGE / 2.0]:
		var rail := CSGPolygon3D.new()
		rail.polygon = PackedVector2Array([
			Vector2(side - 0.12, 0.0), Vector2(side - 0.12, 0.22), Vector2(side + 0.12, 0.22), Vector2(side + 0.12, 0.0)])
		rail.mode = CSGPolygon3D.MODE_PATH
		rail.path_interval_type = CSGPolygon3D.PATH_INTERVAL_DISTANCE
		rail.path_interval = 1.0
		rail.path_rotation = CSGPolygon3D.PATH_ROTATION_PATH_FOLLOW
		rail.path_local = false
		rail.path_joined = true
		rail.material = _material(RAIL, 0.4, 0.6)
		_add_generated(rail)
		rail.path_node = rail.get_path_to(path)

	var sleeper := BoxMesh.new()
	sleeper.size = Vector3(GAUGE + 1.0, 0.12, 0.5)
	var length := path.curve.get_baked_length()
	var count := floori(length / 1.4)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = sleeper
	multimesh.instance_count = count
	for i in count:
		var frame := path.curve.sample_baked_with_rotation(length * i / count, true)
		var at := Transform3D(frame.basis.orthonormalized(), frame.origin + Vector3.UP * 0.06)
		multimesh.set_instance_transform(i, path.global_transform * at)
	var sleepers := MultiMeshInstance3D.new()
	sleepers.multimesh = multimesh
	sleepers.material_override = _material(WOOD)
	_add_generated(sleepers)


func _build_engine() -> AnimatableBody3D:
	var body := _new_car()
	var color := _material(engine_color)
	var dark := _material(DARK)
	_add_box(body, Vector3(2.6, 0.6, 4.4), Vector3(0, 0.9, 0), color)
	# Boiler at the front (-Z), cab at the back with a roof to stand on.
	var boiler := _add_mesh(body, _cylinder(0.95, 2.8), Vector3(0, 2.1, -0.6), color)
	boiler.rotation.x = PI / 2.0
	_add_shape(body, Vector3(1.9, 1.9, 2.8), Vector3(0, 2.1, -0.6))
	_add_mesh(body, _cylinder(0.35, 1.1), Vector3(0, 3.4, -1.4), dark)
	_add_box(body, Vector3(2.5, 2.0, 1.6), Vector3(0, 2.2, 1.4), color)
	_add_box(body, Vector3(2.9, 0.25, 2.0), Vector3(0, 3.3, 1.4), dark)
	var light := _add_mesh(body, _cylinder(0.3, 0.2), Vector3(0, 2.4, -2.05), _material(Color(1.0, 0.95, 0.6), 0.5, 0.0, true))
	light.rotation.x = PI / 2.0
	_add_wheels(body, [-1.4, 0.0, 1.4])
	_bumper = Area3D.new()
	_bumper.collision_layer = 0
	_bumper.collision_mask = 6
	_bumper.monitorable = false
	_add_shape(_bumper, Vector3(3.0, 2.4, 3.0), Vector3(0, 1.3, -3.8))
	body.add_child(_bumper)
	return body


func _build_flat_car(color: Color) -> AnimatableBody3D:
	var body := _new_car()
	_add_box(body, Vector3(2.8, 0.4, 4.2), Vector3(0, DECK_HEIGHT - 0.2, 0), _material(color))
	_add_box(body, Vector3(2.0, 0.3, 3.6), Vector3(0, DECK_HEIGHT - 0.55, 0), _material(DARK), false)
	_add_wheels(body, [-1.3, 1.3])
	return body


func _new_car() -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = true
	_add_generated(body)
	return body


func _add_wheels(body: Node3D, along: Array) -> void:
	var dark := _material(DARK)
	for z: float in along:
		for x: float in [-1.15, 1.15]:
			# The axle node spins; the wheel inside it is turned on its side.
			var axle := Node3D.new()
			axle.position = Vector3(x, WHEEL_RADIUS, z)
			body.add_child(axle)
			var wheel := _add_mesh(axle, _cylinder(WHEEL_RADIUS, 0.3), Vector3.ZERO, dark)
			wheel.rotation.z = PI / 2.0
			_wheels.append(axle)


func _add_box(body: Node3D, size: Vector3, at: Vector3, material: Material, solid := true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add_mesh(body, mesh, at, material)
	if solid:
		_add_shape(body, size, at)


func _add_shape(body: Node3D, size: Vector3, at: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)


func _add_mesh(body: Node3D, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	body.add_child(instance)
	return instance


func _cylinder(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	return mesh


func _material(color: Color, roughness := 0.6, metallic := 0.0, glow := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if glow:
		material.emission_enabled = true
		material.emission = color
	return material


func _add_generated(node: Node) -> void:
	node.set_meta("generated", true)
	add_child(node)
