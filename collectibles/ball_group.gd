@tool
class_name BallGroup
extends Node3D
## Lays out a group of balls so levels don't have to place each one by hand.
## LINE runs along this node's -Z axis (with optional rise and jump-shaped arc);
## RING circles this node. Balls alternate green and blue unless a single kind is chosen.

enum Shape { LINE, RING }
enum Colors { GREEN_AND_BLUE, GREEN, BLUE }

const BALL_SCENE := preload("res://collectibles/ball.tscn")

@export var shape := Shape.LINE:
	set(value):
		shape = value
		_rebuild()
@export_range(1, 60) var count := 5:
	set(value):
		count = value
		_rebuild()
@export var colors := Colors.GREEN_AND_BLUE:
	set(value):
		colors = value
		_rebuild()

@export_group("Line")
## Distance between balls.
@export var spacing := 2.0:
	set(value):
		spacing = value
		_rebuild()
## How much higher the last ball is than the first (for slopes).
@export var rise := 0.0:
	set(value):
		rise = value
		_rebuild()
## Extra height at the middle of the line, for balls that follow a jump.
@export var arc_height := 0.0:
	set(value):
		arc_height = value
		_rebuild()

@export_group("Ring")
@export var radius := 4.0:
	set(value):
		radius = value
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for i in count:
		var ball: Ball = BALL_SCENE.instantiate()
		ball.name = "Ball%d" % i
		ball.kind = _kind_for(i)
		ball.position = _position_for(i)
		add_child(ball)


func _kind_for(index: int) -> Ball.Kind:
	match colors:
		Colors.GREEN:
			return Ball.Kind.GREEN
		Colors.BLUE:
			return Ball.Kind.BLUE
	return Ball.Kind.GREEN if index % 2 == 0 else Ball.Kind.BLUE


func _position_for(index: int) -> Vector3:
	if shape == Shape.RING:
		var angle := TAU * index / count
		return Vector3(sin(angle) * radius, 0.0, cos(angle) * radius)
	var t := 0.0 if count == 1 else float(index) / (count - 1)
	return Vector3(0.0, rise * t + arc_height * 4.0 * t * (1.0 - t), -spacing * index)
