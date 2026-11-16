extends CanvasLayer
## Autoload (MainMenu): the title screen when the game starts, and the pause menu in game
## (Start on the controller, Esc on the keyboard). Same picture both times, with big icon buttons:
## play (start or carry on), home (leave a race, only shown in races) and power (quit the game).
## The menu theme plays while it's open and picks up where it left off next time.
## The game is paused while it's open. Start the game with `-- --no-menu` to skip it at boot.

signal opened
signal closed

## How long the menu takes to fade in and out.
@export var fade_time := 0.2
## How long the music takes to fade in and out.
@export var music_fade_time := 0.8
## The music volume when the menu is open.
@export_range(-40.0, 6.0) var music_volume_db := -6.0

@onready var _root: Control = $Root
@onready var _play: MenuIconButton = $Root/Buttons/Play
@onready var _home: MenuIconButton = $Root/Buttons/Home
@onready var _quit: MenuIconButton = $Root/Buttons/Quit
@onready var _music: AudioStreamPlayer = $Music

var is_open := false
var _fade: Tween
var _music_fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_play.pressed.connect(close)
	_home.pressed.connect(_go_home)
	_quit.pressed.connect(func() -> void: get_tree().quit())
	_open_at_boot.call_deferred()


## Only the real game start shows the title screen: not tests, and not scenes run from the editor.
func _open_at_boot() -> void:
	if "--no-menu" in OS.get_cmdline_user_args():
		return
	var scene := get_tree().current_scene
	if scene and scene.scene_file_path == ProjectSettings.get_setting("application/run/main_scene"):
		open()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if is_open:
			close()
		else:
			open()
	elif is_open and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	if is_open or Travel.is_travelling():
		return
	is_open = true
	get_tree().paused = true
	_home.visible = get_tree().get_first_node_in_group("race") != null
	visible = true
	_fade_to(1.0)
	_music_up(true)
	_play.grab_focus()
	opened.emit()


## Hide the menu and carry on. The game unpauses once the fade is done, so the button press
## that closed the menu doesn't also make Pip jump.
func close() -> void:
	if not is_open:
		return
	is_open = false
	_root.get_viewport().gui_release_focus()
	_music_up(false)
	await _fade_to(0.0).finished
	if is_open:
		return
	visible = false
	get_tree().paused = false
	closed.emit()


func _go_home() -> void:
	is_open = false
	_music_up(false)
	if _fade:
		_fade.kill()
	visible = false
	get_tree().paused = false
	closed.emit()
	Travel.finish_race()


func _fade_to(alpha: float) -> Tween:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_root, "modulate:a", alpha, fade_time)
	return _fade


## Fade the menu theme in (resuming where it stopped) or out (then pause it).
func _music_up(up: bool) -> void:
	if _music_fade:
		_music_fade.kill()
	_music_fade = create_tween()
	if up:
		if not _music.playing and not _music.stream_paused:
			_music.volume_db = -40.0
			_music.play()
		_music.stream_paused = false
		_music_fade.tween_property(_music, "volume_db", music_volume_db, music_fade_time)
	else:
		_music_fade.tween_property(_music, "volume_db", -40.0, music_fade_time)
		_music_fade.tween_callback(func() -> void: _music.stream_paused = true)
