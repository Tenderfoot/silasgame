@tool
class_name TrackWall
extends Node3D
## A crystal wall blocking part of a race track, so racers have to steer round it. It places
## itself on the racing line `at` meters from the start, on the left, in the middle or on the
## right of the road. It also tells the racing line it's there, so the AI racers (and the
## autopilot) know which side to pass on.

enum Side { LEFT, MIDDLE, RIGHT }

## Meta key on the racing line's Path3D holding every wall on it (read by Autopilot.dodge_lane).
const LINE_META := &"track_walls"

@export var line: Path3D:
	set(value):
		line = value
		_rebuild()
## Meters along the racing line from the start line.
@export var at := 50.0:
	set(value):
		at = value
		_rebuild()
@export var side := Side.LEFT:
	set(value):
		side = value
		_rebuild()
@export var color := Color(0.6, 0.45, 1.0):
	set(value):
		color = value
		_rebuild()
@export_group("Size")
## Half the road's width (the tracks are 14 m wide).
@export var road_half_width := 7.0
## A side wall reaches this far past the middle of the road.
@export var past_middle := 0.5
## Width of a wall in the middle of the road.
@export var middle_width := 5.0
@export var depth := 3.0
@export var height := 2.6
@export_group("AI")
## Racers start moving over this many meters before the wall...
@export var approach := 26.0
## ...and stay over until this far past it.
@export var past := 4.0

const ROCK := preload("res://common/greybox.gdshader")


func _ready() -> void:
	_rebuild()
	if not Engine.is_editor_hint() and line:
		var walls: Array = line.get_meta(LINE_META, [])
		walls.append({"at": at, "lane": free_lane(), "either": either_lane(), "approach": approach, "past": past})
		line.set_meta(LINE_META, walls)


func _exit_tree() -> void:
	if Engine.is_editor_hint() or line == null or not is_instance_valid(line):
		return
	var walls: Array = line.get_meta(LINE_META, [])
	walls = walls.filter(func(wall: Dictionary) -> bool: return not is_equal_approx(wall.at, at))
	line.set_meta(LINE_META, walls)


## How far across the road the wall's middle is (+ is right).
func center_offset() -> float:
	match side:
		Side.LEFT:
			return (-road_half_width + past_middle) / 2.0
		Side.RIGHT:
			return (road_half_width - past_middle) / 2.0
	return 0.0


func wall_width() -> float:
	return middle_width if side == Side.MIDDLE else road_half_width + past_middle


## The middle of the open part of the road (+ is right), or 0 for a middle wall (either side).
func free_lane() -> float:
	match side:
		Side.LEFT:
			return (past_middle + road_half_width) / 2.0
		Side.RIGHT:
			return -(past_middle + road_half_width) / 2.0
	return 0.0


## For a middle wall: how far either side of the middle to pass.
func either_lane() -> float:
	return (middle_width / 2.0 + road_half_width) / 2.0


func _rebuild() -> void:
	if not is_inside_tree() or line == null or line.curve == null:
		return
	for child in get_children():
		if child.has_meta("generated"):
			remove_child(child)
			child.queue_free()
	var length := line.curve.get_baked_length()
	var frame := line.global_transform * line.curve.sample_baked_with_rotation(wrapf(at, 0.0, length), true)
	global_transform = Transform3D(frame.basis.orthonormalized(), frame.origin + frame.basis.x.normalized() * center_offset())

	var rock := ShaderMaterial.new()
	rock.shader = ROCK
	rock.set_shader_parameter("base_color", color.darkened(0.35))
	rock.set_shader_parameter("line_color", color.darkened(0.5))
	rock.set_shader_parameter("grid_size", 1.0)
	rock.set_shader_parameter("line_width", 0.05)
	var box := CSGBox3D.new()
	box.size = Vector3(wall_width(), height, depth)
	box.position.y = height / 2.0
	box.use_collision = true
	box.material = rock
	_add_generated(box)

	# A glowing band round the top so it shows up from far down the track.
	var glow := StandardMaterial3D.new()
	glow.albedo_color = color
	glow.emission_enabled = true
	glow.emission = color * 0.8
	var band := CSGBox3D.new()
	band.size = Vector3(wall_width() + 0.1, 0.4, depth + 0.1)
	band.position.y = height - 0.2
	band.material = glow
	_add_generated(band)

	# Crystals growing along the top.
	var count := maxi(1, roundi(wall_width() / 2.5))
	for i in count:
		var crystals := CrystalCluster.new()
		crystals.solid = false
		crystals.count = 3
		crystals.height = 1.6
		crystals.spread = 0.5
		crystals.color = color.lightened(0.25)
		crystals.seed_value = i + roundi(at)
		crystals.position = Vector3((i + 0.5) * wall_width() / count - wall_width() / 2.0, height, 0.0)
		_add_generated(crystals)


func _add_generated(node: Node) -> void:
	node.set_meta("generated", true)
	add_child(node)
