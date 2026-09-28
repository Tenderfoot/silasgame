extends Node
## Scripted playtest: run this scene headless and read the printed measurements.

const TEST_SAVE := "user://test_save.json"

var level: Node
var pip: Pip
var player: Player
var kart: Kart


func _ready() -> void:
	GameState.persist = false
	GameState.reset_progress()
	_load_level()
	_run.call_deferred()


func _load_level() -> void:
	if level:
		level.free()
	level = load("res://world/overworld.tscn").instantiate()
	level.name = "Overworld"
	add_child(level)
	pip = level.get_node("Pip")
	player = pip.player
	kart = pip.kart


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
	await frames(5)


## Save a screenshot when SHOTS_DIR is set and the test runs with a window (not headless).
func shot(name: String) -> void:
	var dir := OS.get_environment("SHOTS_DIR")
	if dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))


func balls_under(path: String) -> Array[Ball]:
	var found: Array[Ball] = []
	for node in level.get_node(path).find_children("*", "Ball", true, false):
		if not node.is_queued_for_deletion():
			found.append(node)
	return found


func value_of(balls: Array[Ball]) -> int:
	var total := 0
	for ball in balls:
		total += ball.get_value()
	return total


func _run() -> void:
	await frames(10)
	var hub_balls := balls_under("Hub")
	var valley_balls := balls_under("DinoValley")
	print("balls: hub %d (worth %d), valley %d (worth %d)" % [hub_balls.size(), value_of(hub_balls), valley_balls.size(), value_of(valley_balls)])

	var gate: BallGate = level.get_node("Hub/Gates/ToDinoValley")

	await shot("1_hub_start")

	# 1. Walk to the valley gate with no balls: it stays shut.
	await put_player(Vector3(0, 0.05, -37), 0.0)
	await frames(30)
	print("gate with %d balls (needs %d): open=%s" % [GameState.total_balls, gate.required_balls, gate.is_open()])

	# 2. Walk into a single ball.
	var ring_ball: Ball = level.get_node("Hub/Balls/AroundMonument/Ball0")
	await put_player(ring_ball.global_position - Vector3(0, 1.2, 0), 0.0)
	await frames(5)
	print("walked into a ball: total=%d" % GameState.total_balls)

	# 3. Drive the kart up the north path through its line of balls.
	await put_player(Vector3(0, 0.05, -10), 0.0)
	await tap("kart_toggle")
	Input.action_press("kart_accelerate")
	await frames(130)
	Input.action_release("kart_accelerate")
	print("drove the north path line: total=%d (6 blue balls there)" % GameState.total_balls)
	await tap("kart_toggle")
	await frames(40)

	# 4. Rainbow ball on the lookout tower is worth 10.
	var before := GameState.total_balls
	await put_player(Vector3(-31, 5.55, 28), 0.0)
	await frames(10)
	print("rainbow on the tower: +%d" % (GameState.total_balls - before))

	# 5. Enough balls now: walk up to the gate and it opens.
	await put_player(Vector3(0, 0.05, -34), 0.0)
	await frames(150)
	var door_shape: CollisionShape3D = gate.get_node("Door/CollisionShape3D")
	await shot("2_gate_open")
	print("gate with %d balls: open=%s, door collision off=%s, saved=%s" % [
		GameState.total_balls, gate.is_open(), door_shape.disabled, GameState.is_gate_open(gate.get_id())])

	# 6. Pressure plate: Pip on foot can't press it, the kart can.
	var plate: PressurePlate = level.get_node("DinoValley/PressurePlate")
	var cage: Cage = level.get_node("DinoValley/Cage")
	await put_player(plate.global_position + Vector3(0, 0.1, 0), 0.0)
	await frames(20)
	print("pip standing on the plate: pressed=%s" % plate.is_pressed())
	await put_player(plate.global_position + Vector3(0, 0.1, 8), 0.0)
	await tap("kart_toggle")
	Input.action_press("kart_accelerate")
	await frames(45)
	Input.action_release("kart_accelerate")
	await frames(90)
	print("kart drove onto the plate: pressed=%s cage open=%s" % [plate.is_pressed(), cage.is_open()])
	await tap("kart_toggle")
	await frames(40)
	before = GameState.total_balls
	await put_player(Vector3(-20, 0.05, -190), 0.0)
	await frames(10)
	print("walked into the open cage: +%d" % (GameState.total_balls - before))

	# 7. Kart jump from the ramp onto the mesa.
	await put_player(Vector3(22, 0.05, -100), 0.0)
	await tap("kart_toggle")
	Input.action_press("kart_accelerate")
	var landed_on_mesa := false
	for i in 300:
		await get_tree().physics_frame
		if i == 95: await shot("4_kart_jump")
		if kart.is_grounded() and kart.global_position.y > 4.0 and kart.global_position.z < -163.0:
			landed_on_mesa = true
			break
	Input.action_release("kart_accelerate")
	print("kart jump to the mesa: landed=%s at %s" % [landed_on_mesa, kart.global_position])
	await frames(30)
	await tap("kart_toggle")
	await frames(40)

	# 8. Climb the dinosaur: walk up the tail and along the back.
	await put_player(Vector3(-22, 0.05, -152), PI)
	player.get_node("CameraRig").look_along(PI)
	Input.action_press("move_forward")
	var highest := 0.0
	for i in 600:
		await get_tree().physics_frame
		highest = maxf(highest, player.global_position.y)
	Input.action_release("move_forward")
	await shot("3_dino_head")
	print("walked up the dino tail and neck: highest %.1f m (back is 10, head is 17)" % highest)

	# 9. Save, reload the world: collected balls stay collected, the gate stays open.
	GameState.save_path = TEST_SAVE
	GameState.persist = true
	GameState.save_progress()
	var saved_total := GameState.total_balls
	GameState.persist = false
	GameState.reset_progress()
	GameState.persist = true
	GameState.load_progress()
	GameState.persist = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("save/load: saved %d, loaded %d" % [saved_total, GameState.total_balls])
	_load_level()
	await frames(10)
	var remaining := balls_under("Hub").size() + balls_under("DinoValley").size()
	gate = level.get_node("Hub/Gates/ToDinoValley")
	print("after reload: %d balls left of %d, gate open=%s" % [remaining, hub_balls.size() + valley_balls.size(), gate.is_open()])
	get_tree().quit()
