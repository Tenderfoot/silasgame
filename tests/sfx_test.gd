extends Node
## Scripted playtest for the sound effects: plays through the moments that should make a sound
## and prints which sounds fired (with pitch), plus the kart engine's pitch at different speeds.

var level: Node
var pip: Pip
var player: Player
var kart: Kart
var heard: Array[String] = []


func _ready() -> void:
	GameState.persist = false
	GameState.reset_progress()
	Travel.record_only = true
	Sfx.played.connect(func(sound_name: String, pitch: float) -> void:
		heard.append(sound_name if is_equal_approx(pitch, 1.0) else "%s@%.2f" % [sound_name, pitch]))
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func tap(action: String) -> void:
	Input.action_press(action)
	await frames(1)
	Input.action_release(action)


func put_player(at: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	await frames(5)


## Print what played since the last call, then start a fresh list.
func report(what: String) -> void:
	var names := heard.map(func(s: String) -> String: return s.split("@")[0] if s.begins_with("jump@") or s.begins_with("land@") or s.begins_with("bounce@") else s)
	print("%s: %s" % [what, ", ".join(names) if not names.is_empty() else "(nothing)"])
	heard.clear()


func _run() -> void:
	level = load("res://world/overworld.tscn").instantiate()
	add_child(level)
	pip = level.get_node("Pip")
	player = pip.player
	kart = pip.kart
	await frames(30)
	heard.clear()

	await tap("jump")
	await frames(60)
	report("jump and land")

	Input.action_press("jump")
	await frames(1)
	Input.action_release("jump")
	await frames(14)
	await tap("jump")
	await frames(90)
	report("double jump and land")

	# A run of balls climbs in pitch; a rainbow ball chimes.
	var balls: Array = level.get_node("Hub/Balls/AroundMonument").get_children().filter(func(b: Node) -> bool: return b is Ball)
	for i in mini(5, balls.size()):
		(balls[i] as Ball).collect()
		await frames(10)
	report("5 balls in a row")
	await put_player(Vector3(-31, 5.55, 28))
	await frames(10)
	report("rainbow ball on the tower")

	await put_player(Vector3(0, 0.05, 20))
	player.fall_out()
	await frames(60)
	report("fall off")

	# Kart: summon, drive, drift to level 2, release for a boost.
	await put_player(Vector3(0, 0.05, -60))
	player.get_node("Model").rotation.y = 0.0
	await tap("kart_toggle")
	await frames(10)
	report("summon kart")
	var engine: AudioStreamPlayer = kart.get_node("Engine")
	print("  engine playing %s, pitch %.2f at rest" % [engine.playing, engine.pitch_scale])
	Input.action_press("kart_accelerate")
	await frames(150)
	print("  engine pitch %.2f at %.0f m/s, %.1f dB" % [engine.pitch_scale, kart.get_speed(), engine.volume_db])
	Input.action_press("move_left")
	Input.action_press("kart_drift")
	await frames(120)
	Input.action_release("kart_drift")
	Input.action_release("move_left")
	await frames(30)
	print("  engine pitch %.2f while boosting at %.0f m/s" % [engine.pitch_scale, kart.get_speed()])
	Input.action_release("kart_accelerate")
	report("drift and boost")
	await tap("kart_toggle")
	await frames(60)
	print("  engine playing after hopping out: %s" % engine.playing)
	report("hop out")

	# Pip on a bouncy cloud (the meadow cloud in the Sky Islands).
	var clouds := level.get_node("SkyIslands").find_children("*", "BouncyCloud", true, false)
	if not clouds.is_empty():
		var cloud: Node3D = clouds[0]
		await put_player(cloud.global_position + Vector3(0, 3, 0))
		await frames(40)
		report("bouncy cloud")

	# The gate to Dino Valley opens with enough balls.
	GameState.collect("test:extra", 20)
	await put_player(Vector3(0, 0.05, -34))
	await frames(60)
	report("gate opens")

	# A race: countdown beeps; AI karts stay quiet.
	level.queue_free()
	await frames(2)
	heard.clear()
	level = load("res://world/dino_loop_race.tscn").instantiate()
	add_child(level)
	var race: Race = level
	await frames(roundi(3.6 * 60))
	report("race countdown")
	var ai_engines := 0
	for racer: Race.Racer in race.racers:
		if not racer.is_pip and (racer.kart.get_node("Engine") as AudioStreamPlayer).playing:
			ai_engines += 1
	print("  AI karts with engines running: %d (should be 0)" % ai_engines)
	level.get_node("RaceHUD").show_finish(1)
	level.get_node("RaceHUD").show_finish(3)
	report("finish 1st, then 3rd")
	get_tree().quit()
