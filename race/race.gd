class_name Race
extends Node3D
## Runs a race: a 3-2-1 countdown, laps counted at checkpoints along the racing line, live
## positions, gentle rubber-banding so the AI stays close but beatable, then results, rewards
## and the trip back to the world. Pip (with `stay_in_kart`) and the AI racers start on the grid
## wherever they're placed in the scene.

signal race_started
## Pip crossed the line for the last time. `place` is 1 for first.
signal pip_finished(place: int)
signal results_closed

enum State { COUNTDOWN, RACING, FINISHED }

## Name used for this race's trophy and rewards in the save file.
@export var race_id := "race"
## The song for this race (it uses its zone's song).
@export var music: AudioStream
@export_range(1, 9) var laps := 3
## The racing line. Its start is the start/finish line, and it runs the way the race goes.
@export var line: Path3D
## Invisible checkpoints spread evenly along the line. A lap only counts once all are passed in order.
@export_range(2, 32) var checkpoints := 8
## Seconds for each number of the countdown.
@export var countdown_step := 1.0

@export_group("Rubber-banding")
## Turn off to see the AI racers drive at their own base speeds.
@export var rubber_banding := true
## An AI racer just ahead of Pip drives at this share of his speed, so he always reels it in...
@export_range(0.5, 1.0) var just_ahead_share := 0.97
## ...easing off further the more it leads, down to this share at slow_down_distance (meters).
@export_range(0.3, 1.0) var far_ahead_share := 0.8
@export var slow_down_distance := 40.0
## AI racers never crawl slower than this, even when Pip stops (m/s).
@export var min_ai_speed := 8.0
## An AI racer this far behind Pip speeds up...
@export var catch_up_distance := 30.0
## ...to this speed (Pip's kart tops out at 22).
@export var catch_up_speed := 21.0
## On the last lap, AI racers behind Pip only keep pace with him, so a lead he earns sticks.
@export var fair_last_lap := true

@export_group("Rewards")
## Balls for finishing the first time, in any place.
@export var finish_reward := 5
## Extra balls (a rainbow ball) and a trophy for winning the first time.
@export var win_reward := 10
## Seconds before the results can be closed with A, and before they close on their own.
@export var results_min_time := 2.0
@export var results_max_time := 20.0

@export_group("Finale")
## A credits scene to show after the results (the finale race). It plays the first time Pip
## finishes, and again whenever he wins.
@export_file("*.tscn") var credits_scene := ""


class Racer:
	var name := ""
	var color := Color.WHITE
	var kart: Kart
	var ai: AiRacer
	var is_pip := false
	## Checkpoints passed, counting every lap. Crossing the start line first makes it 1.
	var passed := 0
	## Meters raced from the start line (negative while still behind it on the grid).
	var distance := 0.0
	var finished := false
	var finish_time := 0.0
	var lap_times: Array[float] = []
	var lap_start := 0.0
	var place := 1


var state := State.COUNTDOWN
var racers: Array[Racer] = []
var pip_racer: Racer
var race_time := 0.0

@onready var _pip: Pip = $Pip
@onready var _hud: RaceHud = $RaceHUD

var _pip_speed := 0.0
var _results_open := false
var _results_timer := 0.0
var _closing := false
var _show_credits := false


func _ready() -> void:
	add_to_group("race")
	Music.play(music)
	pip_racer = Racer.new()
	pip_racer.name = "Pip"
	pip_racer.color = Color(0.82, 0.45, 0.22)
	pip_racer.kart = _pip.kart
	pip_racer.is_pip = true
	racers.append(pip_racer)
	for node in find_children("*", "AiRacer", true, false):
		var ai := node as AiRacer
		var racer := Racer.new()
		racer.name = ai.racer_name
		racer.color = ai.kart_color
		racer.kart = ai.kart
		racer.ai = ai
		ai.autopilot.line = line
		racers.append(racer)
	for racer in racers:
		racer.kart.controls_locked = true
		_update_progress(racer)
	_rank()
	_hud.setup(laps, racers.size())
	_hud.set_place(pip_racer.place)
	_hud.set_lap(1)
	_countdown()


func _countdown() -> void:
	for n in [3, 2, 1]:
		_hud.show_count(n)
		await get_tree().create_timer(countdown_step, false, true).timeout
	_hud.show_count(0)
	for racer in racers:
		racer.kart.controls_locked = false
	state = State.RACING
	race_started.emit()


func _physics_process(delta: float) -> void:
	if state != State.COUNTDOWN:
		race_time += delta
	_pip_speed = lerpf(_pip_speed, maxf(pip_racer.kart.get_speed(), 0.0), 1.0 - exp(-1.5 * delta))
	for racer in racers:
		_update_progress(racer)
	_rank()
	if state == State.RACING:
		_rubber_band()
	_hud.set_place(pip_racer.place)
	_hud.set_lap(lap_of(pip_racer))
	if _results_open:
		_results_timer += delta
		var pressed := Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("kart_accelerate")
		if (_results_timer >= results_min_time and pressed) or _results_timer >= results_max_time:
			_close_results()


## Which lap a racer is on, from 1 to `laps`.
func lap_of(racer: Racer) -> int:
	return clampi((racer.passed - 1) / checkpoints + 1, 1, laps)


func _checkpoint_spacing() -> float:
	return line.curve.get_baked_length() / checkpoints


func _update_progress(racer: Racer) -> void:
	var length := line.curve.get_baked_length()
	var spacing := _checkpoint_spacing()
	var offset := Autopilot.progress_on(line, racer.kart.global_position)

	# Just past the next checkpoint? (Half a gap of leeway, so fast karts can't skip one.)
	if not racer.finished and state != State.COUNTDOWN:
		var next_at := (racer.passed % checkpoints) * spacing
		var past := wrapf(offset - next_at, -length / 2.0, length / 2.0)
		if past >= 0.0 and past < spacing * 0.5:
			racer.passed += 1
			if (racer.passed - 1) % checkpoints == 0:
				_on_crossed_line(racer)

	var last_at := posmod(racer.passed - 1, checkpoints) * spacing
	racer.distance = (racer.passed - 1) * spacing + wrapf(offset - last_at, -length / 2.0, length / 2.0)


func _on_crossed_line(racer: Racer) -> void:
	var laps_done := (racer.passed - 1) / checkpoints
	if laps_done > 0:
		racer.lap_times.append(race_time - racer.lap_start)
	racer.lap_start = race_time
	if laps_done == 0:
		return  # Leaving the grid.
	if laps_done < laps:
		if racer.is_pip and laps_done == laps - 1:
			_hud.flash_last_lap()
		return
	racer.finished = true
	racer.finish_time = race_time
	if racer.is_pip:
		_finish()


## Finished racers in the order they finished, then everyone else by how far they've got.
func _rank() -> void:
	var order := racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool:
		if a.finished != b.finished:
			return a.finished
		if a.finished:
			return a.finish_time < b.finish_time
		return a.distance > b.distance)
	for i in order.size():
		order[i].place = i + 1


func _rubber_band() -> void:
	var last_lap := lap_of(pip_racer) == laps
	for racer in racers:
		if racer.ai == null:
			continue
		var base := racer.ai.base_speed
		var gap := racer.distance - pip_racer.distance
		var speed := base
		if not rubber_banding or racer.finished or pip_racer.finished:
			speed = base
		elif gap > 0.0:
			var share := lerpf(just_ahead_share, far_ahead_share, clampf(gap / slow_down_distance, 0.0, 1.0))
			speed = clampf(_pip_speed * share, min_ai_speed, base)
		elif fair_last_lap and last_lap:
			speed = clampf(_pip_speed, min_ai_speed, base)
		else:
			speed = lerpf(base, maxf(catch_up_speed, base), clampf(-gap / catch_up_distance, 0.0, 1.0))
		racer.ai.autopilot.target_speed = speed


func _finish() -> void:
	state = State.FINISHED
	_rank()
	var place := pip_racer.place
	pip_finished.emit(place)

	# Pip's kart drives itself on a victory lap while the results are up.
	var kart := pip_racer.kart
	var cruise := Autopilot.new()
	cruise.name = "VictoryLap"
	cruise.kart = kart
	cruise.line = line
	cruise.target_speed = 12.0
	cruise.weave_amount = 0.0
	add_child(cruise)
	kart.autopilot = true

	var first_finish := not GameState.is_collected("race:%s:finish" % race_id)
	_show_credits = not credits_scene.is_empty() and (first_finish or place == 1)
	var rewards := _give_rewards(place)
	_hud.show_finish(place)
	await get_tree().create_timer(1.5, false, true).timeout
	_rank()
	var standings: Array[Dictionary] = []
	var order := racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.place < b.place)
	for racer: Racer in order:
		standings.append({"name": racer.name, "color": racer.color, "is_pip": racer.is_pip})
	_hud.show_results(standings, rewards)
	_results_open = true
	_results_timer = 0.0


## Hands out first-time rewards. Returns what was newly earned:
## {"balls": int, "rainbow": int, "trophy": bool}.
func _give_rewards(place: int) -> Dictionary:
	var earned := {"balls": 0, "rainbow": 0, "trophy": false}
	var finish_id := "race:%s:finish" % race_id
	if not GameState.is_collected(finish_id):
		GameState.collect(finish_id, finish_reward)
		earned.balls = finish_reward
	if place == 1:
		var win_id := "race:%s:win" % race_id
		if not GameState.is_collected(win_id):
			GameState.collect(win_id, win_reward)
			earned.rainbow = win_reward
		if not GameState.has_trophy(race_id):
			GameState.award_trophy(race_id)
			earned.trophy = true
	return earned


func _close_results() -> void:
	if _closing:
		return
	_closing = true
	_results_open = false
	results_closed.emit()
	if _show_credits:
		Travel.play_credits(credits_scene)
	else:
		Travel.finish_race()
