extends Node
## Scripted playtest: run this scene headless and read the printed measurements.

var kart: Kart
var ball: RigidBody3D

func _ready() -> void:
	var level: Node = load("res://world/kart_test.tscn").instantiate()
	add_child(level)
	kart = level.get_node("Kart")
	ball = kart.get_node("Ball")
	kart.auto_accelerate = true  # the test drives using the assist
	_run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func place(pos: Vector3, heading: float) -> void:
	ball.global_position = pos + Vector3.UP * 0.5
	ball.linear_velocity = Vector3.ZERO
	kart.heading = heading
	await frames(5)

func release_all() -> void:
	for a in ["move_left", "move_right", "kart_drift", "kart_brake", "kart_accelerate"]:
		Input.action_release(a)

func slip_deg() -> float:
	var v := ball.linear_velocity; v.y = 0
	if v.length() < 1: return 0.0
	var f := Vector3(-sin(kart.heading), 0, -cos(kart.heading))
	return rad_to_deg(f.signed_angle_to(v, Vector3.UP))

func _run() -> void:
	await frames(10)
	print("start: pos=%s heading=%.2f speed=%.2f" % [kart.global_position, kart.heading, kart.get_speed()])

	# 1. auto-accelerate
	await frames(60)
	print("before any input: speed %.1f (auto-accelerate waits for the player)" % kart.get_speed())
	Input.action_press("kart_accelerate"); await frames(1); Input.action_release("kart_accelerate")
	var start_x := ball.global_position.x
	for t in [1, 2, 3]:
		await frames(60)
		print("auto-accel t=%ds speed=%.1f (max %.0f)" % [t, kart.get_speed(), kart.max_speed])
	print("  travelled %.1f m west, drift out sideways z=%.2f" % [start_x - ball.global_position.x, ball.global_position.z])

	# 2. normal turn in the open area north of the track
	await place(Vector3(-60, 0, -70), -PI / 2)
	await frames(150)
	var h0 := kart.heading
	Input.action_press("move_left")
	var slip_sum := 0.0
	for i in 60:
		await get_tree().physics_frame
		slip_sum += slip_deg()
	print("normal turn: yaw rate %.2f rad/s, avg slip %.1f deg, speed %.1f" % [angle_difference(h0, kart.heading), slip_sum / 60, kart.get_speed()])
	release_all()

	# 3. drift
	await place(Vector3(-60, 0, -70), -PI / 2)
	await frames(150)
	h0 = kart.heading
	Input.action_press("move_left")
	Input.action_press("kart_drift")
	slip_sum = 0.0
	var max_slip := 0.0
	var turned := 0.0
	var last_h := kart.heading
	for i in 120:
		await get_tree().physics_frame
		turned += angle_difference(last_h, kart.heading)
		last_h = kart.heading
		slip_sum += slip_deg()
		max_slip = maxf(max_slip, absf(slip_deg()))
	print("drift 2s: turned %.2f rad, avg slip %.1f deg, max %.1f, level=%d, speed %.1f" % [turned, slip_sum / 120, max_slip, kart._drift_level(), kart.get_speed()])
	release_all()
	await frames(2)
	print("  released -> boosting=%s" % kart.is_boosting())
	var top := 0.0
	for i in 60:
		await get_tree().physics_frame
		top = maxf(top, kart.get_speed())
	print("  boost peak speed %.1f" % top)

	# 4. brake and reverse
	await frames(60)
	Input.action_press("kart_brake")
	await frames(60)
	print("brake 1s: speed %.1f" % kart.get_speed())
	await frames(90)
	print("brake 2.5s: speed %.1f (reverse max -%.0f)" % [kart.get_speed(), kart.max_reverse_speed])
	release_all()

	# 5. kicker ramp on the north straight
	await place(Vector3(-40, 0, -34), -PI / 2)
	var max_y := 0.0
	var air_frames := 0
	for i in 240:
		await get_tree().physics_frame
		max_y = maxf(max_y, ball.global_position.y - 0.5)
		if not kart._grounded: air_frames += 1
	print("kicker ramp: peak height %.2f m, airborne %.2f s, x now %.1f" % [max_y, air_frames / 60.0, ball.global_position.x])

	# 6. fall off the world edge through the east gap
	await place(Vector3(80, 0, 0), -PI / 2)
	await frames(60)
	var lowest := INF
	var did_reset := false
	for i in 360:
		await get_tree().physics_frame
		lowest = minf(lowest, ball.global_position.y)
		if kart._resetting: did_reset = true
	print("fall reset: fell to y=%.1f, reset triggered=%s, now grounded=%s at %s" % [lowest, did_reset, kart._grounded, ball.global_position])

	# 7. manual reset button
	Input.action_press("kart_reset"); await frames(2); Input.action_release("kart_reset")
	await frames(60)
	print("manual reset done=%s" % (not kart._resetting))
	get_tree().quit()
