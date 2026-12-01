extends Node
## Scripted playtest for the hub elevator, the Crystal Caves and the credits: run this scene
## headless and read the printed measurements.

var level: Node
var pip: Pip
var player: Player
var kart: Kart


func _ready() -> void:
	GameState.persist = false
	GameState.reset_progress()
	Travel.record_only = true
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


func load_level(path: String, arrival := {}) -> void:
	if level:
		level.free()
	Travel._arrival = arrival
	level = load(path).instantiate()
	add_child(level)
	pip = level.get_node("Pip")
	player = pip.player
	kart = pip.kart
	await frames(5)


func put_player(at: Vector3, yaw: float) -> void:
	if pip.mode == Pip.Mode.DRIVING:
		Input.action_press("kart_toggle")
		await frames(1)
		Input.action_release("kart_toggle")
		await frames(20)
	pip.start_walking_at(at, yaw)
	await frames(5)


func yaw_towards(from: Vector3, to: Vector3) -> float:
	return atan2(-(to.x - from.x), -(to.z - from.z))


func face(yaw: float) -> void:
	player.get_node("Model").rotation.y = yaw
	player.get_node("CameraRig").look_along(yaw)
	await frames(2)


func walk(s: float) -> void:
	Input.action_press("move_forward")
	await seconds(s)
	Input.action_release("move_forward")


## Jump (with a double jump at the top) toward `target`, holding forward until Pip lands.
## Returns the highest point.
func jump_to(target: Vector3, double := true) -> float:
	await face(yaw_towards(player.global_position, target))
	var peak := player.global_position.y
	Input.action_press("move_forward")
	Input.action_press("jump")
	await frames(14)
	Input.action_release("jump")
	var landed := false
	for i in 240:
		await get_tree().physics_frame
		peak = maxf(peak, player.global_position.y)
		var flat := Vector2(target.x - player.global_position.x, target.z - player.global_position.z)
		if flat.length() < 0.8:
			Input.action_release("move_forward")
		if double and i == 10:
			Input.action_press("jump")
		if double and i == 20:
			Input.action_release("jump")
		if i > 25 and player.is_on_floor():
			landed = true
			break
	Input.action_release("move_forward")
	Input.action_release("jump")
	await frames(10)
	return peak


func balls() -> int:
	return GameState.total_balls


func _run() -> void:
	# 1. The hub elevator is shut until all four gates are open and all four races are won.
	await load_level("res://world/overworld.tscn")
	var elevator: Elevator = level.get_node("Hub/Elevator")
	await put_player(Vector3(0, 0.05, 12), 0.0)
	await shot("1_elevator_locked")
	await walk(2.5)
	print("locked: open=%s, Pip stopped at z=%.1f (door at 3.8), trip=%s" % [elevator.is_open(), player.global_position.z, Travel.last_trip])
	for race_id in ["dino_loop", "cloud_circuit", "toy_track"]:
		GameState.award_trophy(race_id)
	for gate: BallGate in level.find_children("To*", "BallGate", true, false):
		gate._is_open = true
	await seconds(0.5)
	print("3 trophies, gates open: open=%s" % elevator.is_open())
	GameState.award_trophy("pixel_circuit")
	await seconds(0.5)
	var gates_shut: BallGate = level.get_node("Hub/Gates/ToSkyIslands")
	print("4 trophies: unlocked=%s" % elevator.is_unlocked())
	gates_shut._is_open = false
	print("  ...but with the sky gate shut: unlocked=%s" % elevator.is_unlocked())
	gates_shut._is_open = true
	await seconds(1.5)
	print("4 trophies and 4 gates: open=%s" % elevator.is_open())

	# 2. A fresh hub with everything won: the door starts open, Pip walks in and rides down.
	await load_level("res://world/overworld.tscn")
	elevator = level.get_node("Hub/Elevator")
	for gate: BallGate in level.find_children("To*", "BallGate", true, false):
		gate._is_open = true
	await seconds(0.5)
	await put_player(Vector3(0, 0.05, 12), 0.0)
	await shot("2_elevator_open")
	Travel.last_trip = {}
	await walk(2.5)
	await seconds(1.0)
	await shot("2b_elevator_ride")
	print("walked in: trip=%s" % Travel.last_trip)

	# ...and in the kart.
	await load_level("res://world/overworld.tscn")
	for gate: BallGate in level.find_children("To*", "BallGate", true, false):
		gate._is_open = true
	await seconds(0.5)
	Travel.last_trip = {}
	pip.start_driving_at(Vector3(0, 0, 16), 0.0)
	await frames(10)
	Input.action_press("kart_accelerate")
	await seconds(1.6)
	Input.action_release("kart_accelerate")
	await seconds(1.0)
	print("drove in: trip=%s" % Travel.last_trip)

	# 3. Arriving in the caves, on foot and driving.
	await load_level("res://world/crystal_caves.tscn", {"elevator": true, "driving": false})
	print("cave arrival on foot: mode=%s at %s facing %.2f" % [Pip.Mode.keys()[pip.mode], player.global_position.snapped(Vector3.ONE * 0.1), player.get_facing_yaw()])
	await seconds(0.5)
	await shot("3_cave_arrival")
	await load_level("res://world/crystal_caves.tscn", {"elevator": true, "driving": true})
	print("cave arrival driving: mode=%s at %s" % [Pip.Mode.keys()[pip.mode], kart.global_position.snapped(Vector3.ONE * 0.1)])
	print("song: %s" % Music.current.resource_path.get_file())

	# 4. Mushrooms: the small one bounces Pip through the balls, the tall one up to the ledge.
	await load_level("res://world/crystal_caves.tscn")
	var start_balls := balls()
	await put_player(Vector3(-24, 4, 2), 0.0)
	var peak := player.global_position.y
	for i in 120:
		await get_tree().physics_frame
		peak = maxf(peak, player.global_position.y)
	print("small mushroom (cap 1.2): bounce peak %.1f, balls +%d" % [peak, balls() - start_balls])
	await put_player(Vector3(-36, 6, -8), 0.0)
	peak = player.global_position.y
	# Wait for the bounce to start rising, then steer for the ledge and double jump at the top.
	for i in 60:
		await get_tree().physics_frame
		if player.velocity.y > 10.0:
			break
	await face(yaw_towards(player.global_position, Vector3(-48, 10, -14)))
	Input.action_press("move_forward")
	var jumped := false
	for i in 240:
		await get_tree().physics_frame
		peak = maxf(peak, player.global_position.y)
		if not jumped and player.velocity.y < 1.0:
			jumped = true
			Input.action_press("jump")
		if jumped and player.global_position.x < -45.0:
			Input.action_release("move_forward")
		if i > 60 and player.is_on_floor():
			break
	Input.action_release("move_forward")
	Input.action_release("jump")
	await seconds(0.5)
	print("tall mushroom (cap 3.5) to the ledge (top 10): peak %.1f, landed at %s, balls now +%d" % [peak, player.global_position.snapped(Vector3.ONE * 0.1), balls() - start_balls])
	await shot("4_ledge")

	# 5. The river: stepping stones across, and falling in fades Pip back.
	await put_player(Vector3(-23, 0.05, -35), 0.0)
	await seconds(0.5)
	await shot("5_river")
	start_balls = balls()
	var stones := [Vector3(-24, 0.4, -40.5), Vector3(-26.5, 0.4, -45), Vector3(-24, 0.4, -49.5), Vector3(-24, 0, -55)]
	var heights: Array[String] = []
	for stone: Vector3 in stones:
		await jump_to(stone, false)
		heights.append("(%.1f, %.1f, %.1f)" % [player.global_position.x, player.global_position.y, player.global_position.z])
	print("stepping stones: landed at %s, ended at z=%.1f (north bank < -52), balls +%d" % [", ".join(heights), player.global_position.z, balls() - start_balls])
	await put_player(Vector3(-10, 0.05, -36), 0.0)
	await seconds(0.5)
	await face(PI * 0.0)
	Input.action_press("move_forward")
	var fall_start := -1.0
	var back_at := 0.0
	for i in 60 * 5:
		await get_tree().physics_frame
		if fall_start < 0.0 and player.global_position.y < -0.5:
			fall_start = i / 60.0
			Input.action_release("move_forward")
		if fall_start >= 0.0 and player.global_position.y > -0.1 and player.is_on_floor():
			back_at = i / 60.0 - fall_start
			break
	Input.action_release("move_forward")
	print("fell in the river: back on safe ground in %.1f s at %s" % [back_at, player.global_position.snapped(Vector3.ONE * 0.1)])

	# 6. The raft carries Pip over (and is never his safe spot).
	var raft: MovingPlatform = level.get_node("River/Raft")
	while raft.position.z < -40.3:
		await get_tree().physics_frame
	await put_player(raft.global_position + Vector3(0, 0.1, 0), 0.0)
	var raft_start := player.global_position.z
	await seconds(1.7)
	await shot("6_raft")
	await seconds(1.7)
	print("raft: carried from z=%.1f to z=%.1f (north bank < -52 for the raft edge), safe spot z=%.1f" % [raft_start, player.global_position.z, player.get_safe_position().z])

	# 7. Lift up to the high ledge, glider across to the crystal pillar and its rainbow.
	var lift: MovingPlatform = level.get_node("CrystalTower/Lift")
	while lift.position.y > 0.1:
		await get_tree().physics_frame
	await put_player(lift.global_position + Vector3(0, 0.1, 0), PI / 2.0)
	await seconds(4.6)
	var lift_top := player.global_position.y
	await walk(0.9)
	print("lift: rode up to %.1f, walked onto the high ledge at %s" % [lift_top, player.global_position.snapped(Vector3.ONE * 0.1)])
	var glider: MovingPlatform = level.get_node("CrystalTower/Glider")
	await put_player(Vector3(-52, 10.05, -83.5), 0.0)
	while glider.position.z < -87.2:
		await get_tree().physics_frame
	start_balls = balls()
	await walk(0.6)
	await seconds(0.3)
	var on_glider := player.global_position
	while glider.position.z > -112.8:
		await get_tree().physics_frame
	await walk(1.0)
	await seconds(0.5)
	print("glider: stepped on at z=%.1f, off onto the pillar at %s, balls +%d (5 + rainbow 10 = 15)" % [on_glider.z, player.global_position.snapped(Vector3.ONE * 0.1), balls() - start_balls])
	await shot("7_pillar")

	# 8. The mine train carries Pip through the tunnel's balls.
	var train: ToyTrain = level.get_node("MineTrain/Train")
	var car: AnimatableBody3D = train._cars[1]
	await put_player(car.global_position + Vector3(0, 1.4, 0), 0.0)
	start_balls = balls()
	var ride_start := player.global_position
	await seconds(8.0)
	print("mine train: carried %.1f m in 8 s, now at %s, safe spot y=%.1f, balls +%d" % [ride_start.distance_to(player.global_position), player.global_position.snapped(Vector3.ONE * 0.1), player.get_safe_position().y, balls() - start_balls])

	# 9. The arch starts the finale; the cave elevator goes back up to the hub.
	Travel.last_trip = {}
	var arch: RaceArch = level.get_node("RaceArch")
	pip.start_driving_at(arch.global_transform * Vector3(0, 0, 10), arch.global_rotation.y)
	await frames(10)
	Input.action_press("kart_accelerate")
	await seconds(2.0)
	Input.action_release("kart_accelerate")
	print("cave arch: trip=%s" % Travel.last_trip)
	await load_level("res://world/crystal_caves.tscn", {"elevator": true, "driving": false})
	Travel.last_trip = {}
	await face(PI)
	await walk(2.5)
	await seconds(1.0)
	print("cave elevator: trip=%s" % Travel.last_trip)
	await load_level("res://world/overworld.tscn", Travel.last_trip.get("arrival", {}))
	print("hub arrival: mode=%s at %s facing %.2f" % [Pip.Mode.keys()[pip.mode], player.global_position.snapped(Vector3.ONE * 0.1), player.get_facing_yaw()])
	await seconds(0.5)
	await shot("9_hub_arrival")

	# 10. Credits: the parade drives by, A ends it after a moment and goes back.
	if level:
		level.free()
		level = null
	var credits: Node3D = load("res://ui/credits.tscn").instantiate()
	add_child(credits)
	Travel.last_trip = {}
	await seconds(3.0)
	await shot("10_credits")
	print("credits after 3 s: parade middle x=%.1f, title alpha %.2f" % [credits.parade_center().x, credits.get_node("Text/Title").modulate.a])
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	print("  A at 3 s: trip=%s (too early)" % Travel.last_trip)
	await seconds(2.0)
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	print("  A at 5 s: trip=%s" % Travel.last_trip)
	print("  parade middle x=%.1f at 5 s" % credits.parade_center().x)
	get_tree().quit()
