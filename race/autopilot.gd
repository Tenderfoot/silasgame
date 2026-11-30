class_name Autopilot
extends Node
## Drives a kart along a racing line (a Path3D) by steering toward a point a little way ahead.
## Used by the AI racers, and to take over Pip's kart once he crosses the finish line.
## Whoever owns it sets `target_speed`; the autopilot slows for corners on its own.

## How far ahead along the line to aim (meters), plus a bit more per m/s of speed.
@export var look_ahead := 6.0
@export var look_ahead_per_speed := 0.35
## How hard to steer for a given angle off course.
@export var steer_gain := 2.5
## Which side of the line to drive on, in meters (+ is right). The road is 14 m wide.
@export var lane := 0.0
## A slow side-to-side wander across the road, so racers don't follow the line perfectly.
@export var weave_amount := 1.5
@export var weave_period := 7.0
## Corner speed as a share of the fastest the kart could take the bend at full lock.
@export_range(0.3, 1.0) var corner_margin := 0.85
## Seconds of crawling (or being stuck on a wall) before hopping back onto the line.
@export var stuck_time := 2.0

var kart: Kart
var line: Path3D
var target_speed := 20.0

const MAX_LANE := 5.0
const STUCK_SPEED := 2.0

var _time := 0.0
var _weave_phase := 0.0
var _stuck_timer := 0.0


func _ready() -> void:
	_weave_phase = randf() * TAU


func _physics_process(delta: float) -> void:
	if kart == null or line == null or not kart.autopilot:
		return
	_time += delta
	var curve := line.curve
	var length := curve.get_baked_length()
	var offset := progress_on(line, kart.global_position)
	var speed := maxf(kart.get_speed(), 0.0)

	# Aim at a point ahead on the line, shifted into this racer's lane.
	var ahead := wrapf(offset + look_ahead + speed * look_ahead_per_speed, 0.0, length)
	var weave := sin(_time * TAU / weave_period + _weave_phase) * weave_amount
	var aim_lane := clampf(lane + weave, -MAX_LANE, MAX_LANE)
	var dodge := dodge_lane(offset)
	if not is_nan(dodge):
		aim_lane = dodge
	var target := _point_in_lane(ahead, aim_lane)
	var to_target := target - kart.global_position
	var wanted_heading := atan2(-to_target.x, -to_target.z)
	var off_course := wrapf(wanted_heading - kart.heading, -PI, PI)
	kart.autopilot_steer = clampf(off_course * steer_gain, -1.0, 1.0)

	# Ease off before bends tighter than the kart can turn at this speed.
	var speed_cap := target_speed
	var bend_check := 20.0
	var bend := absf(wrapf(_heading_at(wrapf(offset + bend_check, 0.0, length)) - _heading_at(offset), -PI, PI))
	if bend > 0.01:
		speed_cap = minf(speed_cap, corner_margin * kart.turn_rate * bend_check / bend)
	kart.autopilot_throttle = clampf(speed_cap / kart.max_speed, 0.0, 1.0)

	_unstick(delta, offset, speed)


## The lane to steer into to get round a wall blocking part of the road just ahead (walls
## register themselves on the racing line; see TrackWall), or NAN when the road ahead is clear.
func dodge_lane(offset: float) -> float:
	var walls: Array = line.get_meta(TrackWall.LINE_META, [])
	if walls.is_empty():
		return NAN
	var length := line.curve.get_baked_length()
	# The next wall coming up (or the one alongside), if it's close enough to steer for.
	var nearest: Dictionary = {}
	var nearest_distance := INF
	for wall: Dictionary in walls:
		var to_wall := wrapf(wall.at - offset, -length / 2.0, length / 2.0)
		if to_wall >= -wall.past and to_wall <= wall.approach and to_wall < nearest_distance:
			nearest = wall
			nearest_distance = to_wall
	if not nearest.is_empty():
		var wall := nearest
		var free_lane: float = wall.lane
		if is_zero_approx(free_lane):
			# A wall in the middle: go round whichever side this racer likes.
			free_lane = wall.either * (1.0 if lane >= 0.0 else -1.0)
		return clampf(free_lane, -MAX_LANE, MAX_LANE)
	return NAN


## How far along `path`'s line `world_point` is, in meters from the start.
static func progress_on(path: Path3D, world_point: Vector3) -> float:
	return path.curve.get_closest_offset(path.to_local(world_point))


func _point_in_lane(offset: float, side: float) -> Vector3:
	var frame := line.curve.sample_baked_with_rotation(offset, true)
	return line.to_global(frame.origin + frame.basis.x * side)


func _heading_at(offset: float) -> float:
	var frame := line.global_transform * line.curve.sample_baked_with_rotation(offset, true)
	var forward := -frame.basis.z
	return atan2(-forward.x, -forward.z)


func _unstick(delta: float, offset: float, speed: float) -> void:
	if kart.controls_locked or speed > STUCK_SPEED:
		_stuck_timer = 0.0
		return
	_stuck_timer += delta
	if _stuck_timer >= stuck_time:
		_stuck_timer = 0.0
		var dodge := dodge_lane(offset)
		var safe_lane := dodge if not is_nan(dodge) else clampf(lane, -MAX_LANE, MAX_LANE)
		kart.place(_point_in_lane(offset, safe_lane), _heading_at(offset))
