extends Node3D
## The main world. When Pip comes back from a race, he arrives in his kart where he left.


func _ready() -> void:
	var arrival := Travel.take_arrival()
	if not arrival.is_empty():
		($Pip as Pip).start_driving_at(arrival.position, arrival.yaw)
