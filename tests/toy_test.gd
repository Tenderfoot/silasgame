extends Node
## Scripted playtest for the Toy Room: run this scene headless and read the printed measurements.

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
	var room := level.get_node("ToyRoom")
	var toy_balls := room.find_children("*", "Ball", true, false)
	var toy_value := 0
	for ball: Ball in toy_balls:
		toy_value += ball.get_value()
	var world_value := 0
	for ball: Ball in level.find_children("*", "Ball", true, false):
		world_value += ball.get_value()
	print("toy room balls: %d (worth %d); whole world worth %d before races" % [toy_balls.size(), toy_value, world_value])

	# 1. The west gate needs 150 balls.
	var gate: BallGate = level.get_node("Hub/Gates/ToToyRoom")
	await put_player(Vector3(-36, 0.05, 0), PI / 2)
	await frames(20)
	print("west gate with %d balls (needs %d): open=%s" % [GameState.total_balls, gate.required_balls, gate.is_open()])
	GameState.collect("test:pocket_money", 150)
	await frames(120)
	print("west gate with %d balls: open=%s" % [GameState.total_balls, gate.is_open()])

	# 2. Walk through the yard and the big door into the bedroom.
	var before := GameState.total_balls
	Input.action_press("move_forward")
	await seconds(6.0)
	Input.action_release("move_forward")
	await seconds(0.5)
	print("walked in from the hub: at %s, balls +%d (13 on the way in)" % [player.global_position, GameState.total_balls - before])
	await shot("1_into_the_room")

	# 3. Walk into the slinky: it throws Pip onto the bed, which bounces him again.
	var spring: Node3D = room.get_node("Bed/Spring")
	before = GameState.total_balls
	await put_player(spring.global_position + Vector3(4, 0.05, 0), PI / 2)
	Input.action_press("move_forward")
	var spring_peak := 0.0
	var first_landing := Vector3.ZERO
	var bed_peak := 0.0
	var falling := false
	for i in 60 * 4:
		await get_tree().physics_frame
		var y := player.global_position.y
		if first_landing == Vector3.ZERO:
			spring_peak = maxf(spring_peak, y)
			if player.velocity.y < 0.0:
				falling = true
			elif falling:
				first_landing = player.global_position  # bounced again: that was the bed
		else:
			bed_peak = maxf(bed_peak, y)
		if i == 90:
			Input.action_release("move_forward")
		if i == 30:
			await shot("2_spring")
	Input.action_release("move_forward")
	print("slinky: peak %.1f m; next bounce at %s (mattress top 6.5, x -128..-150); bed bounce peak %.1f m; balls +%d" % [
		spring_peak, first_landing, bed_peak, GameState.total_balls - before])
	await shot("3_bed")

	# 4. From the bed, a bounce and a double jump reach the teddy's shelf (top at 12).
	var on_bed := Vector3(-145, 8.0, -46)
	var shelf_target := Vector3(-150, 12, -54.5)
	await put_player(on_bed, yaw_towards(on_bed, shelf_target))
	var went_up := false
	var jumped := false
	before = GameState.total_balls
	for i in 60 * 3:
		await get_tree().physics_frame
		if player.velocity.y > 5.0:
			went_up = true
		if went_up and not jumped and player.velocity.y < 1.0:
			jumped = true
			Input.action_press("jump")
			Input.action_press("move_forward")
		if jumped and i % 60 == 20:
			Input.action_release("jump")
		if jumped and player.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await frames(10)
	print("bed to shelf: on floor=%s at %s (shelf top 11), balls +%d" % [player.is_on_floor(), player.global_position, GameState.total_balls - before])
	var rainbow_spot := Vector3(-161, 11, -54)
	player.get_node("Model").rotation.y = yaw_towards(player.global_position, rainbow_spot)
	player.get_node("CameraRig").look_along(yaw_towards(player.global_position, rainbow_spot))
	await frames(2)
	Input.action_press("move_forward")
	await seconds(1.8)
	Input.action_release("move_forward")
	await seconds(0.5)
	print("  walked along the shelf to %s, balls so far +%d (4 blue + rainbow on the shelf)" % [player.global_position, GameState.total_balls - before])
	await shot("4_shelf")

	# 5. Hop up the book stairs onto the desk (top at 9).
	before = GameState.total_balls
	await put_player(Vector3(-119, 0.05, 38), PI / 2)
	var book_peak := await hop_forward(7.0)
	await seconds(0.5)
	print("book stairs: peak %.1f m, ended at %s on floor=%s, balls +%d" % [
		book_peak, player.global_position, player.is_on_floor(), GameState.total_balls - before])
	await shot("5_desk")

	# 6. Climb the counting blocks (1 to 6, top at 12) for the rainbow ball.
	before = GameState.total_balls
	await put_player(Vector3(-76, 0.05, -22), 0.0)
	var block_peak := await hop_forward(4.5)
	await seconds(0.5)
	print("counting blocks: peak %.1f m, ended at %s, balls +%d (5 + rainbow)" % [
		block_peak, player.global_position, GameState.total_balls - before])
	await shot("6_blocks")

	# 7. Ride the train standing on a flat car.
	var train: ToyTrain = room.get_node("TrainSet/Train")
	var car := train.get_car(2)
	before = GameState.total_balls
	await put_player(car.global_position + Vector3.UP * 1.4, 0.0)
	var safe_before := player.get_safe_position()
	var start := player.global_position
	var still_on := true
	var travelled := 0.0
	var last := start
	for i in 60 * 8:
		await get_tree().physics_frame
		travelled += player.global_position.distance_to(last)
		last = player.global_position
		var flat := Vector2(player.global_position.x - car.global_position.x, player.global_position.z - car.global_position.z)
		if flat.length() > 2.5:
			still_on = false
		if i == 60 * 3:
			await shot("7_train_ride")
	print("train ride 8 s: travelled %.1f m (train %.1f m/s), still on the car=%s, height %.2f, safe spot unchanged=%s, balls +%d" % [
		travelled, train.speed, still_on, player.global_position.y, player.get_safe_position() == safe_before, GameState.total_balls - before])
	print("  is on floor=%s, platform velocity %.1f m/s" % [player.is_on_floor(), player.get_platform_velocity().length()])

	# 8. Standing on the track in front of the train: it nudges Pip, nobody gets stuck.
	var line: Path3D = room.get_node("TrainSet/TrainLine")
	var ahead_frame := line.curve.sample_baked_with_rotation(fposmod(train.offset + 6.0, line.curve.get_baked_length()), true)
	var ahead := ahead_frame.origin
	await put_player(ahead + Vector3.UP * 0.05, 0.0)
	var pushed_from := player.global_position
	var engine_from := train.offset
	await seconds(4.0)
	print("in the train's way: Pip moved %.1f m, train moved %.1f m and is going %.1f m/s" % [
		player.global_position.distance_to(pushed_from), train.offset - engine_from, train.get_current_speed()])
	await put_player(ahead + ahead_frame.basis.x.normalized() * 5.0 + Vector3.UP * 0.05, 0.0)
	await seconds(2.0)
	print("  stepped off: train going %.1f m/s again" % train.get_current_speed())

	# 9. Drive the kart up the orange ramp.
	before = GameState.total_balls
	pip.start_driving_at(Vector3(-90, 0, 12), 0.0)
	await frames(5)
	Input.action_press("kart_accelerate")
	var kart_peak := 0.0
	var ramp_resets := 0
	last = kart.global_position
	for i in 60 * 3:
		await get_tree().physics_frame
		kart_peak = maxf(kart_peak, kart.global_position.y)
		if kart.global_position.distance_to(last) > 3.0:
			ramp_resets += 1
		last = kart.global_position
		if i == 70:
			await shot("8_ramp")
	Input.action_release("kart_accelerate")
	await seconds(1.0)
	print("kart ramp: peak %.1f m, now at %s, resets %d, balls +%d (6 over it)" % [kart_peak, kart.global_position, ramp_resets, GameState.total_balls - before])

	# 10. Drive the kart into the slinky.
	pip.start_driving_at(spring.global_position + Vector3(14, 0, 0), PI / 2)
	await frames(5)
	Input.action_press("kart_accelerate")
	kart_peak = 0.0
	for i in 60 * 2:
		await get_tree().physics_frame
		kart_peak = maxf(kart_peak, kart.global_position.y)
	Input.action_release("kart_accelerate")
	await seconds(1.0)
	print("kart into the slinky: peak %.1f m, now at %s" % [kart_peak, kart.global_position])

	# 11. Look around for screenshots.
	await put_player(Vector3(-64, 0.05, 0), PI / 2)
	await seconds(0.5)
	await shot("9_from_the_door")
	await put_player(Vector3(-120, 0.05, -10), yaw_towards(Vector3(-120, 0, -10), Vector3(-139, 0, -44)))
	await seconds(0.5)
	await shot("10_bed_from_floor")
	await put_player(Vector3(-130, 0.05, 6), PI / 2)
	await seconds(0.5)
	await shot("11_race_arch")
	await put_player(Vector3(-45, 0.05, 0), PI / 2)
	await seconds(0.5)
	await shot("12_yard")
	await put_player(Vector3(-20, 0.05, 0), PI / 2)
	await seconds(0.5)
	await shot("13_from_the_hub")
	get_tree().quit()
