extends Node
## Scripted playtest for the music: each zone plays its own song (on foot and driving), the hub
## song plays between them, songs pick up where they left off, the menu hushes the song,
## and races play their zone's song. Prints measurements.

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


func song_name() -> String:
	return Music.current.resource_path.get_file().get_basename() if Music.current else "(none)"


func audible() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in Music.get_children():
		if player.stream == Music.current:
			return player
	return null


func _run() -> void:
	level = load("res://world/overworld.tscn").instantiate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	var pip: Pip = level.get_node("Pip")
	await seconds(2.0)
	var player := audible()
	print("start in the hub: %s, playing %s at %.1f dB" % [song_name(), player.playing and not player.stream_paused, player.volume_db])

	var spots := {
		"Dino Valley": Vector3(0, 0.1, -121),
		"Sky Islands": Vector3(150, 45.1, -127),
		"Toy Room": Vector3(-80, 0.1, 0),
		"Pixel Land": Vector3(0, 0.1, 100),
		"hub again": Vector3(0, 0.1, 20),
	}
	for place: String in spots:
		pip.player.global_position = spots[place]
		pip.player.velocity = Vector3.ZERO
		pip.player.reset_physics_interpolation()
		await seconds(0.5)
		print("walked to %s: %s" % [place, song_name()])

	# The hub song should carry on from where it was, not start again.
	await seconds(2.0)
	print("  hub song position %.1f s (it played ~2 s at the start, so more than 2)" % audible().get_playback_position())

	pip.start_driving_at(Vector3(0, 0.1, -100), PI)
	await seconds(1.0)
	print("driving in Dino Valley: %s" % song_name())
	await seconds(1.0)
	print("  quiet song stopped after crossfade: %s" % ((Music.get_children().filter(func(p: AudioStreamPlayer) -> bool: return p.stream != Music.current and p.playing and not p.stream_paused)).is_empty()))

	MainMenu.open()
	await seconds(1.0)
	player = audible()
	print("menu open: song paused %s, menu theme playing %s" % [player.stream_paused, not MainMenu.get_node("Music").stream_paused])
	MainMenu.close()
	await seconds(1.5)
	print("menu closed: song paused %s at %.1f dB" % [player.stream_paused, player.volume_db])

	level.queue_free()
	await frames(2)
	level = load("res://world/toy_track_race.tscn").instantiate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	await seconds(1.0)
	print("Toy Track race: %s" % song_name())

	get_tree().quit()
