class_name RaceArch
extends Node3D
## A chequered start arch. Drive (or walk) through it to go to a race; afterwards Pip comes
## back out in front of it, in his kart, facing back the way he came.

@export_file("*.tscn") var race_scene := ""
## Which race this arch leads to, to show its trophy on top once it's won.
@export var race_id := ""
## How far in front of the arch Pip reappears after the race (meters).
@export var return_distance := 8.0

@onready var _trigger: Area3D = $Trigger
@onready var _trophy: Node3D = $Trophy


func _ready() -> void:
	_trophy.visible = not race_id.is_empty() and GameState.has_trophy(race_id)
	_trigger.body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _trophy.visible:
		_trophy.rotate_y(delta * 1.5)


func _on_body_entered(body: Node3D) -> void:
	if race_scene.is_empty() or Travel.is_travelling():
		return
	# An empty, parked kart rolling through doesn't count.
	var kart := body.get_parent() as Kart
	if kart and not kart.player_controlled:
		return
	var back := global_transform * Vector3(0.0, 0.0, return_distance)
	Travel.start_race(race_scene, Vector3(back.x, global_position.y, back.z), global_rotation.y + PI)
