@tool
class_name Ball
extends Area3D
## A collectible ball. Green and blue balls are worth 1; big rainbow balls are worth 10.
## Collected by Pip on foot or by driving the kart through it, and remembered in the save.

enum Kind { GREEN, BLUE, RAINBOW }

const VALUES := {Kind.GREEN: 1, Kind.BLUE: 1, Kind.RAINBOW: 10}
const RAINBOW_SHADER := preload("res://collectibles/rainbow.gdshader")

@export var kind := Kind.GREEN:
	set(value):
		kind = value
		if is_node_ready():
			_apply_kind()

static var _materials := {}

@onready var _mesh: MeshInstance3D = $Mesh
@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _burst: GPUParticles3D = $Burst

var _collected := false
var _bob_offset := 0.0


func _ready() -> void:
	_apply_kind()
	if Engine.is_editor_hint():
		return
	if GameState.is_collected(get_id()):
		queue_free()
		return
	_bob_offset = fmod(global_position.x * 0.7 + global_position.z * 0.3, TAU)
	body_entered.connect(func(_body: Node3D) -> void: collect())


## Stable name for this ball in the save file.
func get_id() -> String:
	return str(get_path())


func get_value() -> int:
	return VALUES[kind]


func collect() -> void:
	if _collected:
		return
	_collected = true
	GameState.collect(get_id(), get_value())
	if get_value() >= 10:
		Sfx.play("rainbow")
	else:
		Sfx.play_ball()
	set_deferred("monitoring", false)

	_burst.restart()
	var tween := create_tween()
	tween.tween_property(_mesh, "scale", _mesh.scale * 1.6, 0.08)
	tween.tween_property(_mesh, "scale", Vector3.ZERO, 0.15)
	tween.tween_interval(_burst.lifetime)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _collected:
		return
	var t := Time.get_ticks_msec() / 1000.0
	_mesh.position.y = sin(t * 2.5 + _bob_offset) * 0.15
	_mesh.rotate_y(delta * 1.5)


func _apply_kind() -> void:
	var rainbow := kind == Kind.RAINBOW
	_mesh.scale = Vector3.ONE * (2.0 if rainbow else 1.0)
	_mesh.material_override = _material_for(kind)
	var sphere := SphereShape3D.new()
	sphere.radius = 1.4 if rainbow else 0.9
	_shape.shape = sphere

	var burst_material := _burst.process_material as ParticleProcessMaterial
	burst_material.hue_variation_min = -1.0 if rainbow else 0.0
	burst_material.hue_variation_max = 1.0 if rainbow else 0.0
	burst_material.color = Color(1.0, 0.4, 0.4) if rainbow else _base_color(kind)
	_burst.amount = 40 if rainbow else 14


static func _base_color(ball_kind: Kind) -> Color:
	return Color(0.35, 0.55, 1.0) if ball_kind == Kind.BLUE else Color(0.3, 0.85, 0.35)


static func _material_for(ball_kind: Kind) -> Material:
	if not _materials.has(ball_kind):
		if ball_kind == Kind.RAINBOW:
			var shader_material := ShaderMaterial.new()
			shader_material.shader = RAINBOW_SHADER
			_materials[ball_kind] = shader_material
		else:
			var standard := StandardMaterial3D.new()
			standard.albedo_color = _base_color(ball_kind)
			standard.emission_enabled = true
			standard.emission = _base_color(ball_kind) * 0.3
			standard.roughness = 0.25
			_materials[ball_kind] = standard
	return _materials[ball_kind]
