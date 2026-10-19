extends Node
## Scripted playtest for Pixel Land: run this scene headless and read the printed measurements.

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


func yaw_towards(from: Vector3, to: Vector3) -> float:
	return atan2(-(to.x - from.x), -(to.z - from.z))


## Hold forward and tap jump (with a double jump) every `every` seconds, for `s` seconds.
## Returns the highest Pip got.
func hop_forward(s: float, every := 0.7) -> float:
	var peak := player.global_position.y
	var period := roundi(every * 60)
	Input.action_press("move_forward")
	for i in roundi(s * 60):
		var t := i % period
		if t == 0: Input.action_press("jump")
		if t == 14: Input.action_release("jump")
		if t == 22: Input.action_press("jump")
		if t == 32: Input.action_release("jump")
		await get_tree().physics_frame
		peak = maxf(peak, player.global_position.y)
	Input.action_release("move_forward")
	Input.action_release("jump")
	return peak


func _run() -> void:
	await frames(10)
	var land := level.get_node("PixelLand")
	var land_balls := land.find_children("*", "Ball", true, false)
	var land_value := 0
	for ball: Ball in land_balls:
		land_value += ball.get_value()
	var world_value := 0
	for ball: Ball in level.find_children("*", "Ball", true, false):
		world_value += ball.get_value()
	print("pixel land balls: %d (worth %d); whole world worth %d before races" % [land_balls.size(), land_value, world_value])

	# 1. The south gate needs 220 balls.
	var gate: BallGate = level.get_node("Hub/Gates/ToPixelLand")
	await put_player(Vector3(0, 0.05, 36), PI)
	await frames(20)
	print("south gate with %d balls (needs %d): open=%s" % [GameState.total_balls, gate.required_balls, gate.is_open()])
	GameState.collect("test:pocket_money", 220)
	await frames(120)
	print("south gate with %d balls: open=%s" % [GameState.total_balls, gate.is_open()])

	# 2. Walk through the lobby and into the arcade screen.
	var before := GameState.total_balls
	Input.action_press("move_forward")
	await seconds(4.0)
	await shot("1_lobby")
	await seconds(3.5)
	Input.action_release("move_forward")
	await seconds(0.3)
	print("walked into the game: at %s, balls +%d" % [player.global_position, GameState.total_balls - before])
	await shot("2_inside")

	# 3. Jump up into the bump blocks from underneath.
	before = GameState.total_balls
	var used := 0
	for x in [-8, -4, 0, 4, 8]:
		var block: BumpBlock = land.get_node("BumpBlocks/Block%d" % x)
		await put_player(Vector3(x, 0.05, 92), PI)
		Input.action_press("jump")
		await frames(16)
		Input.action_release("jump")
		await seconds(1.0)
		if block.is_used():
			used += 1
	await seconds(0.6)
	print("bump blocks: %d of 5 popped, balls +%d (4 blue + rainbow)" % [used, GameState.total_balls - before])
	await shot("3_bump_blocks")
	await put_player(Vector3(-4, 0.05, 92), PI)
	Input.action_press("jump")
	await frames(16)
	Input.action_release("jump")
	await seconds(1.0)
	print("  bumping an empty block again: balls +%d" % (GameState.total_balls - before - 14))

	# 4. Climb the pyramid (top at 10) for the rainbow ball.
	before = GameState.total_balls
	await put_player(Vector3(30, 0.05, 98), PI)
	var peak := await hop_forward(3.5)
	await seconds(0.5)
	print("pyramid: peak %.1f m, at %s, balls +%d" % [peak, player.global_position, GameState.total_balls - before])
	await shot("4_pyramid")

	# 5. Ride the ferry across the pool to the island.
	var ferry: MovingPlatform = land.get_node("Pool/Ferry")
	before = GameState.total_balls
	await put_player(ferry.global_position + Vector3(0, 0.05, 0), PI)
	var safe_before := player.get_safe_position()
	var ferry_start := ferry.global_position
	var on_ferry := true
	for i in 60 * 4:
		await get_tree().physics_frame
		var flat := Vector2(player.global_position.x - ferry.global_position.x, player.global_position.z - ferry.global_position.z)
		if flat.length() > 2.2:
			on_ferry = false
		if i == 60 * 2:
			await shot("5_ferry")
	print("ferry 4 s: moved %.1f m, Pip still on it=%s at height %.2f, safe spot unchanged=%s" % [
		ferry.global_position.distance_to(ferry_start), on_ferry, player.global_position.y, player.get_safe_position() == safe_before])
	for i in 60 * 8:
		await get_tree().physics_frame
		if ferry.global_position.z > 123.0:  # nearly at the island
			break
	Input.action_press("move_forward")
	await seconds(0.8)
	Input.action_release("move_forward")
	await seconds(0.5)
	print("  walked off onto the island: at %s on floor=%s, balls +%d (4 + rainbow)" % [player.global_position, player.is_on_floor(), GameState.total_balls - before])

	# 6. Walk into the water: it fades Pip back to dry ground.
	await put_player(Vector3(-35, 0.05, 96), PI)
	var safe := player.get_safe_position()
	await seconds(0.5)
	Input.action_press("move_forward")
	var fell := -1.0
	var back := false
	for i in 60 * 5:
		await get_tree().physics_frame
		if fell < 0.0 and player.global_position.y < -0.3:
			fell = i / 60.0
		if fell >= 0.0 and player.is_respawning():
			Input.action_release("move_forward")
		if fell >= 0.0 and not player.is_respawning() and player.global_position.y > -0.1:
			print("walked into the pool: back after %.1f s at %s (safe spot %s)" % [i / 60.0 - fell, player.global_position, safe])
			back = true
			break
	Input.action_release("move_forward")
	if not back:
		print("walked into the pool: NOT back after 5 s, at %s" % player.global_position)

	# 7. Ride the lift up to its platform (top at 10).
	var lift: MovingPlatform = land.get_node("Lift")
	before = GameState.total_balls
	for i in 60 * 10:
		await get_tree().physics_frame
		if lift.global_position.y < 0.2 and lift.global_position.y > -0.1:
			break
	await put_player(lift.global_position + Vector3(0, 0.05, 0), PI)
	var lift_peak := 0.0
	for i in 60 * 5:
		await get_tree().physics_frame
		lift_peak = maxf(lift_peak, player.global_position.y)
		if lift.global_position.y > 9.6:
			break
	Input.action_press("move_forward")
	await seconds(1.0)
	Input.action_release("move_forward")
	await seconds(0.5)
	print("lift: rode up to %.1f m, stepped off to %s on floor=%s, balls +%d (3 + 6)" % [
		lift_peak, player.global_position, player.is_on_floor(), GameState.total_balls - before])
	await shot("6_lift_top")

	# 8. Stand on the controller's red button: the stairs rise to the high platform.
	var stairs: RisingBlocks = land.get_node("ButtonStairs")
	await put_player(Vector3(-21, 1.1, 170), -PI / 2)
	await seconds(1.5)
	print("pressed the red button: stairs risen=%s, step 4 top at %.1f" % [stairs.is_risen(), (stairs.get_node("Step4") as CSGBox3D).position.y + 4.0])
	await shot("7_button_stairs")
	before = GameState.total_balls
	await put_player(Vector3(-9, 0.05, 172), 0.0)
	peak = await hop_forward(4.0)
	await seconds(0.5)
	print("climbed the stairs: peak %.1f m, at %s, balls +%d (4 + rainbow)" % [peak, player.global_position, GameState.total_balls - before])

	# 9. Drive the kart over the ramp, down the road, and through the arch.
	before = GameState.total_balls
	pip.start_driving_at(Vector3(12, 0, 132), PI)
	await frames(5)
	Input.action_press("kart_accelerate")
	var kart_peak := 0.0
	for i in 60 * 3:
		await get_tree().physics_frame
		kart_peak = maxf(kart_peak, kart.global_position.y)
		if i == 50:
			await shot("8_ramp")
	Input.action_release("kart_accelerate")
	await seconds(1.0)
	print("kart ramp: peak %.1f m, now at %s, balls +%d (6 over it)" % [kart_peak, kart.global_position, GameState.total_balls - before])
	Travel.last_trip = {}
	pip.start_driving_at(Vector3(0, 0, 170), PI)
	await frames(5)
	Input.action_press("kart_accelerate")
	await seconds(2.5)
	Input.action_release("kart_accelerate")
	print("drove into the arch: trip = %s, kart at %s" % [Travel.last_trip, kart.global_position])

	# 10. Screenshots.
	await put_player(Vector3(0, 0.05, 80), PI)
	await seconds(0.5)
	await shot("9_view_south")
	await put_player(Vector3(0, 0.05, 50), 0.0)
	await seconds(0.5)
	await shot("10_cabinet_back")
	await put_player(Vector3(5, 0.05, 182), yaw_towards(Vector3(5, 0, 182), Vector3(-20, 0, 160)))
	await seconds(0.5)
	await shot("11_controller")
	await put_player(Vector3(0, 0.05, 20), PI)
	await seconds(0.5)
	await shot("12_from_the_hub")

	# 11. Reload the world: popped blocks stay empty (their balls are remembered).
	level.free()
	level = load("res://world/overworld.tscn").instantiate()
	add_child(level)
	await frames(5)
	var reloaded: BumpBlock = level.get_node("PixelLand/BumpBlocks/Block0")
	print("after reload: the rainbow bump block is still empty=%s" % reloaded.is_used())
	get_tree().quit()
