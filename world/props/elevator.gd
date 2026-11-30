@tool
class_name Elevator
extends Node3D
## A lift between the hub and the Crystal Caves. Walk or drive in when the door is open and it
## takes Pip to `destination`, where he steps out of that scene's elevator.
## The hub one stays shut until every gate in `gates` is open and every race in
## `required_trophies` is won; the four cups above its door light up gold as they're won.
## The door faces +Z. Builds its own walls, door and cups, so place it on the ground.

## The scene the elevator goes to. That scene needs an Elevator too, for Pip to step out of.
@export_file("*.tscn") var destination := ""
## Races that must be won before the door opens (one cup lights up above the door for each).
@export var required_trophies: PackedStringArray = []:
	set(value):
		required_trophies = value
		_rebuild()
## Gates (BallGates) that must be open before the door opens.
@export var gates: Array[NodePath] = []
## A trophy stand on the roof for this race (the finale), ghostly until it's won.
@export var roof_trophy := "":
	set(value):
		roof_trophy = value
		_rebuild()
## Seconds the door takes to close before the ride.
@export var door_time := 0.6
## Where Pip steps out, in front of the door (meters along +Z from the middle).
@export var step_out_distance := 10.0

signal riding

const INSIDE := 7.0
const WALL := 0.6
const HEIGHT := 9.0
const DOOR_WIDTH := 5.0
const DOOR_HEIGHT := 5.0
const WALL_COLOR := Color(0.58, 0.6, 0.7)
const TRIM_COLOR := Color(1.0, 0.78, 0.25)
const DOOR_COLOR := Color(0.35, 0.65, 0.95)
const GHOST_COLOR := Color(1, 1, 1, 0.25)
const CUP_SCENE := preload("res://world/props/trophy_cup.tscn")
const STAND_SCENE := preload("res://world/props/trophy_stand.tscn")
const GREYBOX := preload("res://common/greybox.gdshader")

var _door: CSGBox3D
var _trigger: Area3D
var _cups: Array[Node3D] = []
var _open := false
var _riding := false
var _check_timer := 0.0


func _ready() -> void:
	_rebuild()
	if Engine.is_editor_hint():
		return
	add_to_group("elevator")
	# Wait until the gates have loaded whether they're open.
	_open_if_unlocked.call_deferred()


func _open_if_unlocked() -> void:
	if is_unlocked():
		_set_open(true, false)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	for cup in _cups:
		cup.rotate_y(delta * 1.2)
	if _open:
		return
	_check_timer += delta
	if _check_timer >= 0.25:
		_check_timer = 0.0
		if is_unlocked():
			_set_open(true, true)


## Every gate open and every required race won.
func is_unlocked() -> bool:
	for race_id in required_trophies:
		if not GameState.has_trophy(race_id):
			return false
	for path in gates:
		var gate := get_node_or_null(path) as BallGate
		if gate and not gate.is_open():
			return false
	return true


func is_open() -> bool:
	return _open


## Where Pip stands after stepping out, and which way he faces (out of the door).
func step_out_spot() -> Dictionary:
	var spot := global_transform * Vector3(0.0, 0.0, step_out_distance)
	return {"position": spot, "yaw": global_rotation.y + PI}


## Put Pip in front of the door, on foot or driving.
func step_out(pip: Pip, driving: bool) -> void:
	var spot := step_out_spot()
	if driving:
		pip.start_driving_at(spot.position, spot.yaw)
	else:
		pip.start_walking_at(spot.position, spot.yaw)


func _set_open(open: bool, animate: bool) -> void:
	_open = open
	var y := -DOOR_HEIGHT - 0.2 if open else DOOR_HEIGHT / 2.0
	if not animate:
		_door.position.y = y
		_door.use_collision = not open
		return
	if open:
		Sfx.play("gate")
		_door.use_collision = false
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(_door, "position:y", y, 1.2 if open else door_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not open:
		tween.tween_callback(func() -> void: _door.use_collision = true)


func _on_body_entered(body: Node3D) -> void:
	if not _open or _riding or destination.is_empty() or Travel.is_travelling():
		return
	var driving := false
	if not body is Player:
		var kart := body.get_parent() as Kart
		if kart == null or not kart.player_controlled:
			return  # An empty parked kart rolling in doesn't count.
		driving = true
	_ride(driving)


func _ride(driving: bool) -> void:
	_riding = true
	riding.emit()
	# Shut the door behind Pip (with no collision, so it can't shove him), then go.
	_door.use_collision = false
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(_door, "position:y", DOOR_HEIGHT / 2.0, door_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Sfx.play("gate", 1.3)
	await tween.finished
	Travel.go_to(destination, {"elevator": true, "driving": driving})


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		if child.has_meta("generated"):
			remove_child(child)
			child.queue_free()
	_cups.clear()
	var half := INSIDE / 2.0
	var outer := INSIDE + WALL * 2.0
	var wall := _material(WALL_COLOR, WALL_COLOR.darkened(0.15))
	var trim := _material(TRIM_COLOR, TRIM_COLOR.darkened(0.2))

	_box("Floor", Vector3(outer, 0.1, outer), Vector3(0, 0.05, 0), trim, true)
	_box("Back", Vector3(outer, HEIGHT, WALL), Vector3(0, HEIGHT / 2.0, -half - WALL / 2.0), wall, true)
	_box("Left", Vector3(WALL, HEIGHT, INSIDE), Vector3(-half - WALL / 2.0, HEIGHT / 2.0, 0), wall, true)
	_box("Right", Vector3(WALL, HEIGHT, INSIDE), Vector3(half + WALL / 2.0, HEIGHT / 2.0, 0), wall, true)
	var side := (outer - DOOR_WIDTH) / 2.0
	var front_z := half + WALL / 2.0
	_box("FrontLeft", Vector3(side, HEIGHT, WALL), Vector3(-(DOOR_WIDTH + side) / 2.0, HEIGHT / 2.0, front_z), wall, true)
	_box("FrontRight", Vector3(side, HEIGHT, WALL), Vector3((DOOR_WIDTH + side) / 2.0, HEIGHT / 2.0, front_z), wall, true)
	_box("Lintel", Vector3(DOOR_WIDTH, HEIGHT - DOOR_HEIGHT, WALL), Vector3(0, (HEIGHT + DOOR_HEIGHT) / 2.0, front_z), wall, true)
	_box("Roof", Vector3(outer + 0.4, 0.6, outer + 0.4), Vector3(0, HEIGHT + 0.3, 0), trim, true)
	_box("DoorFrame", Vector3(DOOR_WIDTH + 0.4, 0.4, WALL + 0.2), Vector3(0, DOOR_HEIGHT + 0.2, front_z), trim, false)

	_door = _box("Door", Vector3(DOOR_WIDTH, DOOR_HEIGHT, 0.3), Vector3(0, DOOR_HEIGHT / 2.0, front_z), \
		_material(DOOR_COLOR, DOOR_COLOR.lightened(0.3)), true)

	var light := OmniLight3D.new()
	light.position = Vector3(0, HEIGHT - 1.5, 0)
	light.omni_range = 9.0
	light.light_color = Color(1.0, 0.9, 0.7)
	_add_generated(light)

	# One cup per race above the door, ghostly until that race is won.
	var count := required_trophies.size()
	for i in count:
		var cup: Node3D = CUP_SCENE.instantiate()
		cup.scale = Vector3.ONE * 1.1
		cup.position = Vector3((i - (count - 1) / 2.0) * 1.3, DOOR_HEIGHT + 1.2, front_z + WALL / 2.0 + 0.5)
		_add_generated(cup)
		_cups.append(cup)
		if Engine.is_editor_hint() or not GameState.has_trophy(required_trophies[i]):
			_ghost(cup)

	if not roof_trophy.is_empty():
		var stand: TrophyStand = STAND_SCENE.instantiate()
		stand.race_id = roof_trophy
		stand.position = Vector3(0, HEIGHT + 0.6, 0)
		_add_generated(stand)

	_trigger = Area3D.new()
	_trigger.collision_layer = 0
	_trigger.collision_mask = 6
	_trigger.monitorable = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(INSIDE - 2.0, 3.0, INSIDE - 2.5)
	shape.shape = box
	shape.position = Vector3(0, 1.5, -0.6)
	_trigger.add_child(shape)
	_add_generated(_trigger)
	if not Engine.is_editor_hint():
		_trigger.body_entered.connect(_on_body_entered)


func _box(box_name: String, size: Vector3, at: Vector3, material: Material, solid: bool) -> CSGBox3D:
	var box := CSGBox3D.new()
	box.name = box_name
	box.size = size
	box.position = at
	box.material = material
	box.use_collision = solid
	_add_generated(box)
	return box


func _material(base: Color, line: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = GREYBOX
	material.set_shader_parameter("base_color", base)
	material.set_shader_parameter("line_color", line)
	material.set_shader_parameter("grid_size", 1.0)
	material.set_shader_parameter("line_width", 0.04)
	return material


func _ghost(node: Node3D) -> void:
	var ghost := StandardMaterial3D.new()
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.albedo_color = GHOST_COLOR
	ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D"):
		mesh.material_override = ghost
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_generated(node: Node) -> void:
	node.set_meta("generated", true)
	add_child(node)
