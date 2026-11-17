@tool
class_name MusicZone
extends Node3D
## An invisible box that sets the song while Pip (or the kart he's driving) is inside it.
## `ZoneMusic` in the overworld checks these; outside all of them, its default song plays.
## Boxes shouldn't overlap; if they do, the first one found wins.

## The song for this zone.
@export var song: AudioStream
## The box's size in metres, centred on this node (it doesn't rotate).
@export var size := Vector3(100, 200, 100):
	set(value):
		size = value
		update_gizmos()


func _ready() -> void:
	add_to_group("music_zone")


func has_point(point: Vector3) -> bool:
	var local := point - global_position
	return absf(local.x) <= size.x / 2.0 and absf(local.y) <= size.y / 2.0 and absf(local.z) <= size.z / 2.0
