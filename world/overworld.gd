extends Node3D
## A world Pip walks around in (the overworld, the Crystal Caves). When he comes back from a
## race, he arrives in his kart where he left; when he comes by elevator, he steps out of it.

## A song to play here. Leave empty in the overworld, where ZoneMusic picks the song.
@export var music: AudioStream


func _ready() -> void:
	if music:
		Music.play(music)
	var arrival := Travel.take_arrival()
	if arrival.is_empty():
		return
	var pip := $Pip as Pip
	if arrival.get("elevator", false):
		var elevator := get_tree().get_first_node_in_group("elevator") as Elevator
		if elevator:
			elevator.step_out(pip, arrival.get("driving", false))
			return
	if arrival.has("position"):
		pip.start_driving_at(arrival.position, arrival.yaw)
