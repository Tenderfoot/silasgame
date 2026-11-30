extends Node
## Autoload (Travel): takes Pip from the world into a race and back again, with a fade.
## Remembers where he left the world so he comes back out at the same spot, in his kart.

## Tests set this so trips are only recorded in `last_trip`, not taken.
var record_only := false
## The most recent trip asked for: {"scene": path, "arrival": {...}}.
var last_trip := {}

var _arrival := {}
var _return_trip := {}
var _travelling := false


## Leave the world for `race_scene`. Afterwards Pip comes back to `back_at` (ground level),
## driving and facing `back_yaw`.
func start_race(race_scene: String, back_at: Vector3, back_yaw: float) -> void:
	_return_trip = {
		"scene": get_tree().current_scene.scene_file_path if get_tree().current_scene else "",
		"arrival": {"position": back_at, "yaw": back_yaw},
	}
	_go(race_scene, {})


## Leave a race and go back to where Pip came from (or the main scene, if the race was
## started straight from the editor).
func finish_race() -> void:
	var scene: String = _return_trip.get("scene", "")
	if scene.is_empty():
		scene = ProjectSettings.get_setting("application/run/main_scene")
	_go(scene, _return_trip.get("arrival", {}))
	_return_trip = {}


## Where the scene that just loaded should put Pip: {"position": Vector3, "yaw": float},
## or empty for its usual starting spot. Only answers once.
func take_arrival() -> Dictionary:
	var arrival := _arrival
	_arrival = {}
	return arrival


## Go to another scene (the elevator between the hub and the Crystal Caves). The new scene reads
## `arrival` from `take_arrival()`.
func go_to(scene: String, arrival: Dictionary) -> void:
	_go(scene, arrival)


## After a race, show the credits first. The credits scene calls `finish_race()` when it ends,
## which still takes Pip back to where the race started.
func play_credits(credits_scene: String) -> void:
	_go(credits_scene, {})


func is_travelling() -> bool:
	return _travelling


func _go(scene: String, arrival: Dictionary) -> void:
	last_trip = {"scene": scene, "arrival": arrival}
	if record_only or _travelling:
		return
	_travelling = true
	_arrival = arrival
	await ScreenFader.fade_through(func() -> void: get_tree().change_scene_to_file(scene), 0.4, 0.2, 0.4)
	_travelling = false
