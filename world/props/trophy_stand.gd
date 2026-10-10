class_name TrophyStand
extends Node3D
## A pedestal for a race trophy. Shows a see-through "ghost" cup until the race is won,
## then the real gold one, slowly turning.

@export var race_id := ""

const GHOST_COLOR := Color(1, 1, 1, 0.25)

@onready var _cup: Node3D = $Cup


func _ready() -> void:
	if GameState.has_trophy(race_id):
		return
	var ghost := StandardMaterial3D.new()
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.albedo_color = GHOST_COLOR
	ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mesh: MeshInstance3D in _cup.find_children("*", "MeshInstance3D"):
		mesh.material_override = ghost
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func has_trophy() -> bool:
	return GameState.has_trophy(race_id)


func _physics_process(delta: float) -> void:
	_cup.rotate_y(delta * (1.2 if has_trophy() else 0.4))
