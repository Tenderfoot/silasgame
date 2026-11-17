extends Node
## Scripted playtest for the main / pause menu: pausing really freezes the world and the race
## countdown, Start (or the play button) carries on without making Pip jump, and the home
## button leaves a race. Prints measurements; run with a window and SHOTS_DIR for screenshots.

var level: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.persist = false
	GameState.reset_progress()
	Travel.record_only = true
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func seconds(s: float) -> void:
	await frames(roundi(s * Engine.physics_ticks_per_second))


func shot(name: String) -> void:
	var dir := OS.get_environment("SHOTS_DIR")
	if dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))


func press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await frames(1)
	event = InputEventAction.new()
	event.action = action
	event.pressed = false
	Input.parse_input_event(event)
	await frames(1)


## Press and release the controller's A button: it's both jump and "accept" in menus.
func press_a() -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_A
	event.pressed = true
	Input.parse_input_event(event)
	await frames(2)
	event = InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_A
	event.pressed = false
	Input.parse_input_event(event)
	await frames(1)


func _run() -> void:
	print("menu open at test start: %s (should be false: only the real game start shows it)" % MainMenu.is_open)

	level = load("res://world/overworld.tscn").instantiate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	var player: Player = level.get_node("Pip/Player")
	await seconds(1.0)

	# Pause on foot: Pip mid-jump should hang in the air.
	Input.action_press("jump")
	await frames(6)
	Input.action_release("jump")
	await frames(2)
	await press("pause")
	var y_paused := player.global_position.y
	print("pause: open %s, tree paused %s, home shown %s" % [MainMenu.is_open, get_tree().paused, MainMenu.get_node("Root/Buttons/Home").visible])
	await seconds(1.0)
	await shot("menu_pause")
	var music: AudioStreamPlayer = MainMenu.get_node("Music")
	print("  music playing %s at %.1f dB" % [music.playing and not music.stream_paused, music.volume_db])
	print("  Pip's height moved %.3f m in 1 s paused (should be 0)" % absf(player.global_position.y - y_paused))

	await press("pause")
	await seconds(0.5)
	print("start again: open %s, tree paused %s" % [MainMenu.is_open, get_tree().paused])
	await seconds(0.5)
	print("  music paused after closing: %s" % music.stream_paused)
	await seconds(1.5)

	# Carry on with the play button (A / Enter), with Pip standing still: he mustn't jump.
	var y_ground := player.global_position.y
	await press("pause")
	await seconds(0.3)
	print("play button focused: %s" % (get_viewport().gui_get_focus_owner() == MainMenu.get_node("Root/Buttons/Play")))
	await press_a()
	await seconds(0.6)
	print("play button: open %s, tree paused %s" % [MainMenu.is_open, get_tree().paused])
	var peak := 0.0
	for i in 60:
		peak = maxf(peak, player.global_position.y - y_ground)
		await frames(1)
	print("  Pip rose %.2f m after closing (should be about 0: the press doesn't jump)" % peak)

	# B / Esc also carries on.
	await press("pause")
	await seconds(0.3)
	await press("ui_cancel")
	await seconds(0.5)
	print("back button: open %s, tree paused %s" % [MainMenu.is_open, get_tree().paused])

	level.queue_free()
	await frames(2)

	# In a race: the countdown waits while paused, and home leaves the race.
	level = load("res://world/dino_loop_race.tscn").instantiate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	var race: Race = level
	await seconds(1.0)
	await press("pause")
	print("race pause: open %s, home shown %s" % [MainMenu.is_open, MainMenu.get_node("Root/Buttons/Home").visible])
	await seconds(5.0)
	await shot("menu_race")
	print("  race state after 5 s paused: %s (should still be COUNTDOWN)" % Race.State.keys()[race.state])
	Travel.last_trip = {}
	MainMenu.get_node("Root/Buttons/Home").pressed.emit()
	await frames(2)
	print("home button: open %s, tree paused %s, trip to %s" % [MainMenu.is_open, get_tree().paused, Travel.last_trip.get("scene", "(none)")])

	get_tree().quit()
