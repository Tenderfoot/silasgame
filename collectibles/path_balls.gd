@tool
class_name PathBalls
extends Node3D
## Lays a line of balls along a Path3D, such as a curving road, so they follow its bends and hills.
## Keep this node at the origin; the balls are placed in world space from the path.

@export var path: Path3D:
	set(value):
		path = value
		_rebuild()
## Where the line starts and ends, in meters along the path.
@export var from_offset := 0.0:
	set(value):
		from_offset = value
		_rebuild()
@export var to_offset := 20.0:
	set(value):
		to_offset = value
		_rebuild()
@export_range(1, 60) var count := 5:
	set(value):
		count = value
		_rebuild()
## Height above the path, and distance to the side (+ is right).
@export var height := 1.2:
	set(value):
		height = value
		_rebuild()
@export var side := 0.0:
	set(value):
		side = value
		_rebuild()
@export var colors := BallGroup.Colors.GREEN_AND_BLUE:
	set(value):
		colors = value
		_rebuild()

const BALL_SCENE := preload("res://collectibles/ball.tscn")


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree() or path == null or path.curve == null:
		return
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for i in count:
		var t := 0.0 if count == 1 else float(i) / (count - 1)
		var frame := path.curve.sample_baked_with_rotation(lerpf(from_offset, to_offset, t), true)
		var point := path.to_global(frame.origin + frame.basis.x * side) + Vector3.UP * height
		var ball: Ball = BALL_SCENE.instantiate()
		ball.name = "Ball%d" % i
		ball.kind = _kind_for(i)
		add_child(ball)
		ball.global_position = point


func _kind_for(index: int) -> Ball.Kind:
	match colors:
		BallGroup.Colors.GREEN:
			return Ball.Kind.GREEN
		BallGroup.Colors.BLUE:
			return Ball.Kind.BLUE
	return Ball.Kind.GREEN if index % 2 == 0 else Ball.Kind.BLUE
