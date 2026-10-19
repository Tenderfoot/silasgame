class_name BoostPad
extends Area3D
## A speed strip on the road: any kart that drives over it gets a boost, AI racers included.

## Seconds of boost, like a mini-turbo (a full drift charge gives 1.2).
@export var boost_time := 1.0


func _ready() -> void:
	body_entered.connect(func(body: Node3D) -> void:
		var kart := body.get_parent() as Kart
		if kart:
			kart.boost(boost_time))
