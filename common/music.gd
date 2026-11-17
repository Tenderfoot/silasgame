extends Node
## Autoload (Music): plays one looping song at a time and crossfades to the next.
## Each song remembers where it got to, so walking back into a zone carries on its song
## instead of starting over. While the main menu is open the song fades out and waits.

## Volume of the zone and race songs.
@export_range(-40.0, 6.0) var volume_db := -8.0
## Seconds to crossfade from one song to the next.
@export var crossfade_time := 1.5
## Seconds to fade out when the menu opens, and back in when it closes.
@export var menu_fade_time := 0.4

const SILENT_DB := -40.0

## The song playing (or waiting under the menu), or null.
var current: AudioStream

var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _resume_at := {}
var _fades: Array[Tween] = [null, null]
var _held := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)
	MainMenu.opened.connect(_hold.bind(true))
	MainMenu.closed.connect(_hold.bind(false))
	_held = MainMenu.is_open


## Crossfade to `song` (null fades to silence). Asking for the song already playing does nothing.
func play(song: AudioStream) -> void:
	if song == current:
		return
	var old := _players[_active]
	if current and old.playing:
		_resume_at[current] = old.get_playback_position()
	_fade(_active, SILENT_DB, crossfade_time, true)
	current = song
	if not song:
		return
	_active = 1 - _active
	var player := _players[_active]
	player.stream = song
	player.volume_db = SILENT_DB
	player.play(_resume_at.get(song, 0.0))
	player.stream_paused = _held
	if not _held:
		_fade(_active, volume_db, crossfade_time, false)


func _hold(held: bool) -> void:
	_held = held
	var player := _players[_active]
	if not current:
		return
	if held:
		_fade(_active, SILENT_DB, menu_fade_time, true)
	else:
		player.stream_paused = false
		_fade(_active, volume_db, menu_fade_time, false)


## Fade player `index` to `db`; when `then_pause`, pause it once it's silent.
func _fade(index: int, db: float, time: float, then_pause: bool) -> void:
	if _fades[index]:
		_fades[index].kill()
	var player := _players[index]
	var tween := create_tween()
	tween.tween_property(player, "volume_db", db, time)
	if then_pause:
		tween.tween_callback(func() -> void: player.stream_paused = true)
	_fades[index] = tween
