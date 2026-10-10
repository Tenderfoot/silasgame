extends Node
## Scripted playtest for the Sky Islands: run this scene headless and read the printed measurements.

var level: Node
var pip: Pip
var player: Player
var kart: Kart


func _ready() -> void:
	GameState.persist = false
	GameState.reset_progress()
	Travel.record_only = true
	level = load("res://world/overworld.tscn").instantiate()
	level.name = "Overworld"
	add_child(level)
	pip = level.get_node("Pip")
	player = pip.player
	kart = pip.kart
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func seconds(s: float) -> void:
	await frames(roundi(s * Engine.physics_ticks_per_second))


## Save a screenshot when SHOTS_DIR is set and the test runs with a window (not headless).
func shot(name: String) -> void:
	var dir := OS.get_environment("SHOTS_DIR")
	if dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))


func put_player(at: Vector3, yaw: float) -> void:
	if pip.mode == Pip.Mode.DRIVING:
		Input.action_press("kart_toggle")
		await frames(1)
		Input.action_release("kart_toggle")
		await frames(20)
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.get_node("Model").rotation.y = yaw
	player.get_node("CameraRig").look_along(yaw)
	player.reset_physics_interpolation()
	await frames(5)


func hold(action: String, s: float) -> void:
	Input.action_press(action)
	await seconds(s)
	Input.action_release(action)


func _run() -> void:
	await frames(10)
	var sky_balls := level.get_node("SkyIslands").find_children("*", "Ball", true, false)
	var sky_value := 0
	for ball: Ball in sky_balls:
		sky_value += ball.get_value()
	print("sky balls: %d (worth %d)" % [sky_balls.size(), sky_value])

	# 1. The east gate needs 50 balls.
	var gate: BallGate = level.get_node("Hub/Gates/ToSkyIslands")
	await put_player(Vector3(36, 0.05, 0), -PI / 2)
	await frames(20)
	print("east gate with %d balls (needs %d): open=%s" % [GameState.total_balls, gate.required_balls, gate.is_open()])
	GameState.collect("test:pocket_money", 50)
	await frames(120)
	print("east gate with %d balls: open=%s" % [GameState.total_balls, gate.is_open()])
	await shot("1_rainbow_road")

	# 2. Drive up the rainbow road (an autopilot does the steering).
	var road: Path3D = level.get_node("SkyIslands/RainbowRoad/Line")
	pip.start_driving_at(Vector3(40, 0, 0), -PI / 2)
	var pilot := Autopilot.new()
	pilot.kart = kart
	pilot.line = road
	pilot.target_speed = 18.0
	pilot.weave_amount = 0.0
	level.add_child(pilot)
	kart.autopilot = true
	var top := 0.0
	var resets := 0
	var last := kart.global_position
	var climb_time := 0.0
	for i in 60 * 40:
		await get_tree().physics_frame
		top = maxf(top, kart.global_position.y)
		if kart.global_position.distance_to(last) > 3.0:
			resets += 1
			print("    rainbow road reset at %.1f s: fell from %s" % [i / 60.0, last])
		last = kart.global_position
		if i == 60 * 8:
			await shot("2_climbing")
		if kart.global_position.z < -27.0 and kart.global_position.y > 44.0:
			climb_time = i / 60.0
			break
	kart.autopilot = false
	pilot.queue_free()
	print("drove up the rainbow road: reached landing=%s in %.1f s, top %.1f m, resets %d, kart at %s" % [
		climb_time > 0.0, climb_time, top, resets, kart.global_position])
	await seconds(0.5)
	await shot("3_landing")

	# 3. Walk into the meadow's bouncy cloud.
	var cloud: BouncyCloud = level.get_node("SkyIslands/MeadowCloud")
	var before := GameState.total_balls
	await put_player(cloud.global_position + Vector3(0, 0.05, 5), 0.0)
	Input.action_press("move_forward")
	var peak := 0.0
	for i in 60 * 2:
		await get_tree().physics_frame
		peak = maxf(peak, player.global_position.y)
		if i == 45:
			Input.action_release("move_forward")
			await shot("4_bounce")
	Input.action_release("move_forward")
	await seconds(1.5)
	print("pip bounced on the meadow cloud: peak %.1f m above the island, balls +%d (3 above it)" % [peak - 45.0, GameState.total_balls - before])

	# 4. Drive the kart into it.
	pip.start_driving_at(cloud.global_position + Vector3(14, 0, 0), PI / 2)
	Input.action_press("kart_accelerate")
	var kart_peak := 0.0
	for i in 60 * 2:
		await get_tree().physics_frame
		kart_peak = maxf(kart_peak, kart.global_position.y)
	Input.action_release("kart_accelerate")
	await seconds(1.0)
	print("kart bounced on the meadow cloud: peak %.1f m above the island" % (kart_peak - 45.0))

	# 5. Hop from the first balloon to the second, with a double jump.
	var b1: Node3D = level.get_node("SkyIslands/Balloons/Balloon1")
	var b2: Node3D = level.get_node("SkyIslands/Balloons/Balloon2")
	var to_b2 := b2.global_position - b1.global_position
	await put_player(b1.global_position + Vector3(0, 0.05, 0), atan2(-to_b2.x, -to_b2.z))
	Input.action_press("move_forward")
	Input.action_press("jump")
	for i in 90:
		if i == 18: Input.action_release("jump")
		if i == 25: Input.action_press("jump")
		if i == 37: Input.action_release("jump")
		await get_tree().physics_frame
		if i > 30 and player.is_on_floor():
			break
	Input.action_release("move_forward")
	await frames(10)
	var flat_gap := Vector2(player.global_position.x - b2.global_position.x, player.global_position.z - b2.global_position.z).length()
	print("balloon hop: on floor=%s, %.1f m from balloon 2's centre, height %.1f (basket top %.1f)" % [
		player.is_on_floor(), flat_gap, player.global_position.y, b2.global_position.y])
	await put_player(b1.global_position + Vector3(0, 0.05, 2), atan2(-to_b2.x, -to_b2.z))
	await shot("5_balloons")

	# 6. The castle's bouncy cloud reaches the top of the big tower.
	var tower_cloud: BouncyCloud = level.get_node("SkyIslands/Castle/TowerCloud")
	before = GameState.total_balls
	await put_player(tower_cloud.global_position + Vector3(0, 1.0, 0), PI)
	var tower_peak := 0.0
	for i in 60 * 3:
		await get_tree().physics_frame
		tower_peak = maxf(tower_peak, player.global_position.y)
		if i == 18:
			Input.action_press("move_forward")
		if i == 45:
			Input.action_release("move_forward")
	await shot("6_tower_top")
	print("castle cloud: peak %.1f m, landed at height %.1f (tower top 60), on floor=%s, rainbow +%d" % [
		tower_peak, player.global_position.y, player.is_on_floor(), GameState.total_balls - before])

	# 7. Walking off the edge: the fall zone fades Pip back quickly.
	await put_player(Vector3(150, 45.05, -127), 0.0)
	var safe := player.get_safe_position()
	Input.action_press("move_forward")
	var fall_start := -1.0
	var back := false
	for i in 60 * 5:
		await get_tree().physics_frame
		if fall_start < 0.0 and player.global_position.y < 44.0:
			fall_start = i / 60.0
		if fall_start >= 0.0 and player.is_respawning():
			Input.action_release("move_forward")
		if fall_start >= 0.0 and not player.is_respawning() and player.global_position.y > 44.0:
			print("walked off the meadow: fell %.1f s, back on the meadow at %s (safe spot %s)" % [
				i / 60.0 - fall_start, player.global_position, safe])
			back = true
			break
	Input.action_release("move_forward")
	if not back:
		print("walked off the meadow: NOT back after 5 s, at %s" % player.global_position)

	# 8. A full sweep of the islands for screenshots.
	await put_player(Vector3(138, 45.05, -95), 0.0)
	await seconds(0.5)
	await shot("7_race_arch")
	await put_player(Vector3(100, 45.05, -110), PI / 2)
	await seconds(0.5)
	await shot("8_castle")
	get_tree().quit()
