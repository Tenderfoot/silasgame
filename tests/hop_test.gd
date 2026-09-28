extends Node
## Scripted playtest: run this scene headless and read the printed measurements.

var pip: Pip
var player: Player
var kart: Kart


func _ready() -> void:
	var level: Node = load("res://world/playground.tscn").instantiate()
	add_child(level)
	pip = level.get_node("Pip")
	player = pip.player
	kart = pip.kart
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func tap(action: String) -> void:
	Input.action_press(action)
	await frames(1)
	Input.action_release(action)


func put_player(at: Vector3, yaw: float) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.get_node("Model").rotation.y = yaw
	player.reset_physics_interpolation()
	await frames(10)


## Save a screenshot when SHOTS_DIR is set and the test runs with a window (not headless).
func shot(name: String) -> void:
	var dir := OS.get_environment("SHOTS_DIR")
	if dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))


func mode_name() -> String:
	return Pip.Mode.keys()[pip.mode]


func _run() -> void:
	await frames(20)
	print("start: mode=%s kart stowed=%s visible=%s" % [mode_name(), kart.is_stowed(), kart.visible])

	# 1. Summon on the spot.
	await put_player(Vector3(-10, 0.05, 20), -PI / 2)  # facing +X with open ground ahead
	var at := player.global_position
	await tap("kart_toggle")
	await frames(5)
	print("summon: mode=%s stowed=%s kart-to-pip %.2f m, driver visible=%s, pip visible=%s" % [
		mode_name(), kart.is_stowed(), kart.global_position.distance_to(at),
		kart.get_node("Model/Body/Driver").visible, player.visible])
	await frames(25)
	print("  camera blended onto kart camera: %.3f m apart" % pip.get_node("Camera3D").global_position.distance_to(kart.get_camera().global_position))
	await shot("1_summoned")

	# 2. Drive, then hop out at speed.
	Input.action_press("kart_accelerate")
	await frames(90)
	Input.action_release("kart_accelerate")
	var speed := kart.get_speed()
	await shot("2_driving")
	await tap("kart_toggle")
	await frames(1)
	print("hop out at %.1f m/s: mode=%s pip-kart %.2f m, pip velocity up %.1f / horizontal %.1f" % [
		speed, mode_name(), player.global_position.distance_to(kart.global_position),
		player.velocity.y, Vector2(player.velocity.x, player.velocity.z).length()])
	await frames(6)
	await shot("3_hopped_out")
	await frames(144)
	print("  2.5 s later: parked kart speed %.2f, driver visible=%s, pip on floor=%s" % [
		kart.get_speed(), kart.get_node("Model/Body/Driver").visible, player.is_on_floor()])

	# 3. Hop back into the parked kart from nearby: the kart shouldn't move.
	var parked := kart.global_position
	await put_player(parked + Vector3(2.5, 0.05, 0), 0.0)
	await tap("kart_toggle")
	await frames(25)
	print("hop into parked kart: mode=%s kart moved %.2f m" % [mode_name(), kart.global_position.distance_to(parked)])
	await tap("kart_toggle")
	await frames(60)

	# 4. Far from the kart: it poofs over to Pip.
	await put_player(Vector3(-20, 0.05, -20), 0.0)
	await tap("kart_toggle")
	await frames(5)
	print("summon from afar: mode=%s kart-to-pip %.2f m" % [mode_name(), kart.global_position.distance_to(Vector3(-20, 0, -20))])
	await tap("kart_toggle")
	await frames(60)

	# 5. Tight spot against a wall: no room, so no kart.
	await put_player(Vector3(-25.2, 0.05, 5), 0.0)
	await tap("kart_toggle")
	await frames(5)
	print("summon against wall: mode=%s (expect ON_FOOT)" % mode_name())

	# 6. Summon mid-jump: the kart appears in the air and lands.
	await put_player(Vector3(10, 0.05, 20), 0.0)
	Input.action_press("jump")
	await frames(20)
	Input.action_release("jump")
	var air_height := player.global_position.y
	await tap("kart_toggle")
	await frames(2)
	var kart_air := kart.global_position.y
	await frames(90)
	print("mid-air summon at %.1f m: mode=%s kart started at %.1f m, now grounded=%s" % [air_height, mode_name(), kart_air, kart.is_grounded()])
	await tap("kart_toggle")
	await frames(60)

	# 7. Hop out with a wall on the kart's right: Pip lands on the left instead.
	await put_player(Vector3(-24.0, 0.05, 5), PI)
	await tap("kart_toggle")
	await frames(20)
	var kart_x := kart.global_position.x
	await tap("kart_toggle")
	await frames(2)
	print("hop out with wall on right: kart x=%.1f, pip x=%.1f (wall at -25.5, expect pip to the right of the kart in world x)" % [kart_x, player.global_position.x])
	get_tree().quit()
