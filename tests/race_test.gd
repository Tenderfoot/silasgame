extends Node
## Scripted playtest: run this scene headless and read the printed measurements.
## Pip's kart is driven by an autopilot at a fixed speed to stand in for players of different skill.

## Set RACE_SCENE in the environment to test another track, e.g. res://world/cloud_circuit_race.tscn.
var race_scene := "res://world/dino_loop_race.tscn"

var level: Node
var race: Race


func _ready() -> void:
	if not OS.get_environment("RACE_SCENE").is_empty():
		race_scene = OS.get_environment("RACE_SCENE")
	print("track: %s" % race_scene)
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


func load_scene(path: String) -> Node:
	if level:
		level.free()
	level = load(path).instantiate()
	add_child(level)
	return level


func load_race() -> void:
	race = load_scene(race_scene)
	await frames(2)


## Let an autopilot drive Pip's kart at `speed` m/s (22 is flat out).
func pip_autopilot(speed: float) -> Autopilot:
	var kart := race.pip_racer.kart
	var pilot := Autopilot.new()
	pilot.kart = kart
	pilot.line = race.line
	pilot.target_speed = speed
	pilot.weave_amount = 0.0
	race.add_child(pilot)
	kart.autopilot = true
	return pilot


func standings() -> String:
	var order := race.racers.duplicate()
	order.sort_custom(func(a: Race.Racer, b: Race.Racer) -> bool: return a.place < b.place)
	var parts: Array[String] = []
	for r: Race.Racer in order:
		parts.append("%s %.0f m" % [r.name, r.distance])
	return ", ".join(parts)


func run_race(label: String, speed: float, idle_first := 0.0) -> int:
	await load_race()
	var pilot := pip_autopilot(speed)
	if idle_first > 0.0:
		pilot.target_speed = 0.0
	await race.race_started
	var start_time := race.race_time
	if idle_first > 0.0:
		await seconds(idle_first)
		print("  %s: after idling %.0f s: %s" % [label, idle_first, standings()])
		pilot.target_speed = speed
	var timeout := 300.0
	var falls := {}
	var last := {}
	for r in race.racers:
		falls[r.name] = 0
		last[r.name] = r.kart.global_position
	var frame := 0
	while race.state != Race.State.FINISHED and race.race_time - start_time < timeout:
		await get_tree().physics_frame
		frame += 1
		for r in race.racers:
			if r.kart.global_position.distance_to(last[r.name]) > 3.0:
				falls[r.name] += 1  # a reset teleport
			last[r.name] = r.kart.global_position
		if frame % (60 * 20) == 0:
			print("    t=%3.0f lap %d place %d | %s" % [race.race_time, race.lap_of(race.pip_racer), race.pip_racer.place, standings()])
	var pip := race.pip_racer
	var leader_gap := 0.0
	for r in race.racers:
		if r != pip and not r.finished:
			leader_gap = maxf(leader_gap, pip.distance - r.distance)
	var laps: Array[String] = []
	for t in pip.lap_times:
		laps.append("%.1f" % t)
	print("  %s: Pip finished=%s place %d in %.1f s (laps %s) | %s" % [
		label, pip.finished, pip.place, pip.finish_time, ", ".join(laps), standings()])
	print("    resets: %s" % falls)
	return pip.place


func _run() -> void:
	# 1. The countdown holds everyone still, even with the gas held down.
	await load_race()
	var kart := race.pip_racer.kart
	Input.action_press("kart_accelerate")
	await seconds(2.5)
	await shot("1_grid")
	print("countdown: state=%s pip speed %.1f, AI speeds %s (all locked)" % [
		Race.State.keys()[race.state], kart.get_speed(),
		race.racers.slice(1).map(func(r: Race.Racer) -> String: return "%.1f" % r.kart.get_speed())])
	await race.race_started
	await seconds(2.0)
	print("2 s after GO: pip speed %.1f, place %d" % [kart.get_speed(), race.pip_racer.place])
	Input.action_release("kart_accelerate")

	# 2. A lap of AI only (Pip parked on the grid), to check the AI gets round cleanly.
	await load_race()
	race.rubber_banding = false
	await race.race_started
	var lone := race.racers[1]
	var resets := 0
	var last_position := lone.kart.global_position
	var lap_line_time := 0.0
	for i in 60 * 45:
		await get_tree().physics_frame
		if lone.kart.global_position.distance_to(last_position) > 3.0:
			resets += 1
		last_position = lone.kart.global_position
		if i == 60 * 8: await shot("2_ai_racing")
		if lone.lap_times.size() >= 1:
			lap_line_time = lone.lap_times[0]
			break
	print("AI %s alone: first lap %.1f s, track %.0f m, teleports %d, lap done=%s" % [
		lone.name, lap_line_time, race.line.curve.get_baked_length(), resets, lone.lap_times.size() >= 1])

	# 3. Whole races at different skill levels (no drifting, no boosts on purpose).
	print("races (Pip on autopilot at a fixed speed):")
	var place_fast := await run_race("flat out 22", 22.0)
	var rewards_after_win := GameState.total_balls
	print("  rewards after first race: balls=%d trophy=%s" % [rewards_after_win, GameState.has_trophy(race.race_id)])
	await seconds(1.6)
	await shot("3_results")
	var hud: RaceHud = race.get_node("RaceHUD")
	print("  results showing=%s" % hud.is_showing_results())
	await seconds(race.results_min_time)
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	await frames(2)
	print("  pressed A: trip back = %s" % Travel.last_trip)
	await run_race("steady kid 17", 17.0)
	print("  balls after a second race: %d (no repeat rewards)" % GameState.total_balls)
	await run_race("wobbly kid 13", 13.0)
	await run_race("idle 15 s then 20", 20.0, 15.0)

	# 4. Back in the world: the arch starts the race, Pip arrives back driving, the trophy shows.
	var race_id := race.race_id
	var places := {
		"dino_loop": ["Hub/DinoLoopTrophy", "DinoValley/RaceArch"],
		"cloud_circuit": ["Hub/CloudCircuitTrophy", "SkyIslands/RaceArch"],
		"toy_track": ["Hub/ToyTrackTrophy", "ToyRoom/RaceArch"],
		"pixel_circuit": ["Hub/PixelCircuitTrophy", "PixelLand/RaceArch"],
		"crystal_cavern": ["Hub/Elevator", "RaceArch", "res://world/crystal_caves.tscn"],
	}
	var stand_path: String = places[race_id][0]
	var arch_path: String = places[race_id][1]
	var world_scene: String = places[race_id][2] if places[race_id].size() > 2 else "res://world/overworld.tscn"
	var world := load_scene("res://world/overworld.tscn")
	await frames(5)
	var stand: Node = world.get_node(stand_path)
	if stand is Elevator:
		stand = stand.find_children("*", "TrophyStand", true, false)[0]
	print("hub trophy stand shows the cup=%s" % (stand as TrophyStand).has_trophy())
	world = load_scene(world_scene)
	await frames(5)
	var pip: Pip = world.get_node("Pip")
	var arch: RaceArch = world.get_node(arch_path)
	print("arch trophy visible=%s" % arch.get_node("Trophy").visible)
	Travel.last_trip = {}
	pip.start_driving_at(arch.global_transform * Vector3(0, 0, 10), arch.global_rotation.y)
	await frames(10)
	await shot("4_arch")
	Input.action_press("kart_accelerate")
	await seconds(2.0)
	Input.action_release("kart_accelerate")
	print("drove through the arch: trip = %s" % Travel.last_trip)
	Travel.finish_race()
	print("  the way back: %s" % Travel.last_trip)
	Travel._arrival = Travel.last_trip.get("arrival", {})
	world = load_scene(world_scene)
	await frames(5)
	pip = world.get_node("Pip")
	print("arrived back: mode=%s at %s facing %.2f" % [Pip.Mode.keys()[pip.mode], pip.kart.global_position, pip.kart.heading])
	await frames(30)
	await shot("5_back")
	get_tree().quit()
