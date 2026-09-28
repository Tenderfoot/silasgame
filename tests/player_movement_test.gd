extends Node
## Scripted playtest: run this scene headless and read the printed measurements.

var player: CharacterBody3D

func _ready() -> void:
	for a in ["move_left","move_right","move_forward","move_back","jump","camera_left","camera_right","camera_up","camera_down"]:
		assert(InputMap.has_action(a), "missing action " + a)
	var level: Node = load("res://world/test_level.tscn").instantiate()
	add_child(level)
	player = level.get_node("Player")
	_run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func max_height_while(n: int) -> float:
	var m := -INF
	for i in n:
		await get_tree().physics_frame
		m = maxf(m, player.global_position.y)
	return m

func _run() -> void:
	await frames(30)
	print("start pos: ", player.global_position, " on_floor=", player.is_on_floor())

	Input.action_press("jump")
	var h1 := await max_height_while(40)
	Input.action_release("jump")
	await frames(30)
	print("single jump peak: %.2f (target 2.2)  on_floor after=%s" % [h1, player.is_on_floor()])

	Input.action_press("jump"); await frames(2); Input.action_release("jump")
	var h2 := await max_height_while(10)
	print("short hop peak (released early): %.2f" % h2)
	await frames(40)

	Input.action_press("jump")
	var peak := await max_height_while(24)
	Input.action_release("jump"); await frames(1)
	Input.action_press("jump")
	var dpeak := await max_height_while(40)
	Input.action_release("jump")
	await frames(40)
	print("double jump peak: %.2f (target ~4.0)" % maxf(peak, dpeak))

	var p0 := player.global_position
	Input.action_press("move_forward")
	await frames(60)
	Input.action_release("move_forward")
	var p1 := player.global_position
	print("walk 1s: moved %.2f m toward -Z (max 7), facing yaw=%.2f" % [p0.z - p1.z, player.get_node("Model").rotation.y])
	await frames(30)
	print("stopped: horizontal speed %.2f" % Vector2(player.velocity.x, player.velocity.z).length())

	var safe := player.global_position
	player.global_position = Vector3(0, 3, -46)  # over the void between gap platforms
	player.reset_physics_interpolation()
	await frames(150)
	print("respawn: pos=%s safe=%s dist=%.2f on_floor=%s" % [player.global_position, safe, player.global_position.distance_to(safe), player.is_on_floor()])

	var shadow: Decal = player.get_node("BlobShadow")
	print("shadow visible=%s at y=%.2f" % [shadow.visible, shadow.global_position.y])
	get_tree().quit()
