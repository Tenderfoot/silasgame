extends Node
## Autoload (Sfx): plays short sound effects by name from assets/sounds (e.g. `Sfx.play("jump")`).
## The sounds are made by tools/make_sfx.gd; any of them can be swapped for a WAV with the same name.
## Sounds pause with the game, so they wait under the pause menu.

## Overall sound-effect volume.
@export_range(-40.0, 6.0) var volume_db := -4.0
## Balls grabbed within this many seconds of each other count as a run, and each plays a note higher.
@export var ball_run_time := 0.7
## How many semitones the ball sound can climb in a run.
@export var ball_run_max := 12

## Per-sound volume trims (dB), to balance them against each other.
const TRIMS := {
	"jump": -8.0,
	"double_jump": -7.0,
	"land": -6.0,
	"fall": -5.0,
	"pop": -8.0,
	"poof": -5.0,
	"drift_ding": -9.0,
	"boost": -4.0,
	"ball": -7.0,
	"rainbow": -3.0,
	"gate": 0.0,
	"bounce": -5.0,
	"beep": -6.0,
	"go": -4.0,
	"win": -2.0,
	"finish": -2.0,
}
const POOL_SIZE := 12

## Fired for every sound played (the tests listen to it).
signal played(sound_name: String, pitch: float)

var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _ball_run := 0
var _last_ball_time := -100.0


func _ready() -> void:
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_pool.append(player)


## Play sound `sound_name`, optionally higher or lower (`pitch`) and louder or quieter (`gain_db`).
func play(sound_name: String, pitch := 1.0, gain_db := 0.0) -> void:
	var stream := get_stream(sound_name)
	if not stream:
		return
	var player := _free_player()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume_db + TRIMS.get(sound_name, 0.0) + gain_db
	player.play()
	played.emit(sound_name, pitch)


## A green or blue ball. Balls grabbed close together climb up a major scale.
func play_ball() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_ball_run = _ball_run + 1 if now - _last_ball_time < ball_run_time else 0
	_last_ball_time = now
	const SCALE := [0, 2, 4, 5, 7, 9, 11, 12]
	var step: int = SCALE[_ball_run % SCALE.size()] + 12 * (_ball_run / SCALE.size())
	play("ball", pow(2.0, mini(step, ball_run_max) / 12.0))


## The sound `sound_name` as a stream (loaded once), or null if there's no such file.
func get_stream(sound_name: String) -> AudioStream:
	if not _cache.has(sound_name):
		var path := "res://assets/sounds/%s.wav" % sound_name
		_cache[sound_name] = load(path) if ResourceLoader.exists(path) else null
		if not _cache[sound_name]:
			push_warning("Sfx: no sound called %s" % sound_name)
	return _cache[sound_name]


## A player that isn't busy, or else the one that started longest ago.
func _free_player() -> AudioStreamPlayer:
	for i in POOL_SIZE:
		var player := _pool[(_next + i) % POOL_SIZE]
		if not player.playing:
			_next = (_next + i + 1) % POOL_SIZE
			return player
	var oldest := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	return oldest
