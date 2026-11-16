class_name ZoneMusic
extends Node
## Picks the overworld song from where Pip is: the song of the `MusicZone` he's in, or
## `default_song` (the hub's) when he's in none of them.

## Played when Pip isn't inside any MusicZone.
@export var default_song: AudioStream
@export var pip: Pip
## Seconds between checks of where Pip is.
@export var check_interval := 0.25

var _wait := 0.0


func _ready() -> void:
	# Deferred, so the title screen at boot has already opened and the song waits under it.
	_update.call_deferred()


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = check_interval
		_update()


## The song for where Pip is now.
func song_here() -> AudioStream:
	var at := pip.kart.get_seat_position() if pip.mode == Pip.Mode.DRIVING else pip.player.global_position
	for zone: MusicZone in get_tree().get_nodes_in_group("music_zone"):
		if zone.has_point(at):
			return zone.song
	return default_song


func _update() -> void:
	if pip:
		Music.play(song_here())
