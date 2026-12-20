extends "res://tests/test_harness.gd"
## Player movement checks: walking, sprint, dodge, slopes, steps, ledges, walls.
## Positions below match the test stations in scenes/arenas/graybox_arena.tscn.

const OPEN_FLOOR: Vector3 = Vector3(0.0, 0.2, 14.0)


func _run_tests() -> void:
	await _test_spawn_and_input_map()
	await _test_walk_and_sprint()
	await _test_camera_relative_movement()
	await _test_dodge()
	await _test_jump()
	await _test_slopes()
	await _test_ledge()
	await _test_steps()
	await _test_walls()


func _test_spawn_and_input_map() -> void:
	section("spawn and input map")
	for action in PLAYER_ACTIONS + ["attack_primary", "ability_primary", "pause"]:
		check("input action exists: " + action, InputMap.has_action(action))
	check("on floor after spawn", player.is_on_floor(), str(player.global_position))


func _test_walk_and_sprint() -> void:
	section("walk and sprint")
	await place(OPEN_FLOOR)
	var start: Vector3 = player.global_position
	await hold("move_forward", 1.0)
	var moved: Vector3 = player.global_position - start
	var speed: float = player.get_horizontal_speed()
	check("W moves toward -Z at walk speed", moved.z < -4.5 and absf(moved.x) < 0.05 and absf(speed - walk.walk_speed) < 0.1, "moved=%s speed=%.2f" % [moved, speed])
	check("model faces the movement direction", player.get_facing_direction().dot(Vector3.FORWARD) > 0.99)

	release_all()
	await frames(20)
	check("stops without input", player.get_horizontal_speed() < 0.01)

	await place(OPEN_FLOOR)
	Input.action_press("sprint")
	await hold("move_forward", 1.0)
	speed = player.get_horizontal_speed()
	check("sprint speed", absf(speed - walk.sprint_speed) < 0.1 and player.is_sprinting(), "speed=%.2f" % speed)


func _test_camera_relative_movement() -> void:
	section("camera-relative movement")
	await place(OPEN_FLOOR, 90.0)
	var start: Vector3 = player.global_position
	await hold("move_forward", 1.0)
	var moved: Vector3 = (player.global_position - start).normalized()
	var camera_forward: Vector3 = -rig.get_flat_basis().z
	check("W follows the camera after a 90 degree turn", moved.dot(camera_forward) > 0.99, "moved=%s" % moved)

	await place(OPEN_FLOOR, 90.0)
	start = player.global_position
	await hold("move_right", 1.0)
	moved = (player.global_position - start).normalized()
	check("D strafes to the camera's right", moved.dot(rig.get_flat_basis().x) > 0.99, "moved=%s" % moved)


func _test_dodge() -> void:
	section("dodge")
	var counts: Dictionary = {"started": 0, "ended": 0}
	dodge.started.connect(func(_direction: Vector3) -> void: counts.started += 1)
	dodge.ended.connect(func() -> void: counts.ended += 1)

	await place(OPEN_FLOOR)
	var start: Vector3 = player.global_position
	await tap("dodge")
	await frames(2)
	check("dodge becomes active", player.is_dodging())
	while player.is_dodging():
		await physics_frame
	var moved: Vector3 = player.global_position - start
	check("standing dodge covers dodge.distance going forward", absf(-moved.z - dodge.distance) < 0.2 and absf(moved.x) < 0.05, "moved=%s" % moved)
	await frames(20)
	check("started and ended fire once each", counts.started == 1 and counts.ended == 1, str(counts))

	await tap("dodge")
	await frames(3)
	check("cooldown blocks an immediate second dodge", not player.is_dodging() and counts.started == 1, "cooldown_left=%.2f" % dodge.get_cooldown_left())

	await frames(40)
	Input.action_press("move_right")
	await tap("dodge")
	start = player.global_position
	await frames(20)
	moved = player.global_position - start
	check("dodge with input follows the input direction", moved.x > 4.0 and counts.started == 2, "moved=%s" % moved)


func _test_jump() -> void:
	section("jump")
	var jump: PlayerJump = player.get_node("Jump")
	await place(OPEN_FLOOR)
	var floor_y: float = player.global_position.y
	var peak: float = 0.0
	await tap("jump")
	for i in 30:
		await physics_frame
		peak = maxf(peak, player.global_position.y - floor_y)
		if i == 10:
			# A second press in mid-air must do nothing.
			tap("jump")
	check("a jump reaches about jump_height, with no double jump", absf(peak - jump.jump_height) < 0.15, "peak=%.2f m" % peak)
	await frames(40)
	check("the player lands back on the floor", player.is_on_floor() and absf(player.global_position.y - floor_y) < 0.02)


func _test_slopes() -> void:
	section("slopes")
	await _check_ramp("15 degree ramp", -7.5, true)
	await _check_ramp("30 degree ramp", 0.0, true)
	await _check_ramp("50 degree ramp", 7.5, false)

	# Sprint down the 30 degree ramp. The player should stay glued to it.
	await place(Vector3(0.0, 2.2, -20.0), 180.0)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	var airborne_frames: int = 0
	for i in 90:
		await physics_frame
		if not player.is_on_floor():
			airborne_frames += 1
	check("sprinting down a ramp stays grounded", airborne_frames <= 1 and player.global_position.y < 0.3, "airborne_frames=%d" % airborne_frames)


func _check_ramp(label: String, ramp_x: float, should_climb: bool) -> void:
	await place(Vector3(ramp_x, 0.2, -8.0))
	await hold("move_forward", 4.0)
	var reached_top: bool = player.global_position.y > 1.95
	var expectation: String = "blocks the player"
	if should_climb:
		expectation = "climbs to the platform"
	check("%s %s" % [label, expectation], reached_top == should_climb, "y=%.2f" % player.global_position.y)


func _test_ledge() -> void:
	section("ledge")
	await place(Vector3(4.0, 2.2, -20.0), 180.0)
	await hold("move_forward", 1.5)
	release_all()
	await frames(60)
	check("walks off the 2 m ledge and lands on the floor", absf(player.global_position.y) < 0.05 and player.is_on_floor(), "pos=%s" % player.global_position)


func _test_steps() -> void:
	section("steps")
	# Informational: records which step heights the capsule climbs. Platform top is y = 1.2.
	var stairs: Dictionary = {"10 cm": -5.5, "20 cm": 0.0, "40 cm": 5.5}
	for step_label: String in stairs:
		await place(Vector3(10.0, 0.2, stairs[step_label]), -90.0)
		await hold("move_forward", 3.0)
		info("%s steps: reached y=%.2f" % [step_label, player.global_position.y])

	await place(Vector3(3.5, 0.2, 0.0), 90.0)
	await hold("move_forward", 1.0)
	check("steps onto the 10 cm center dais", absf(player.global_position.y - 0.1) < 0.02, "y=%.3f" % player.global_position.y)


func _test_walls() -> void:
	section("walls")
	# The east wall face is at x = 24. The capsule radius is 0.4.
	await place(Vector3(20.0, 0.2, 14.0), -90.0)
	Input.action_press("sprint")
	await hold("move_forward", 2.0)
	check("wall stops a sprint", _is_inside_arena(), "x=%.3f" % player.global_position.x)

	await tap("dodge")
	await frames(30)
	check("dodging into a wall does not tunnel", _is_inside_arena(), "x=%.3f" % player.global_position.x)

	await place(Vector3(22.0, 0.2, 22.0), -90.0)
	Input.action_press("move_forward")
	Input.action_press("move_right")
	Input.action_press("sprint")
	await frames(120)
	check("pushing into a corner stays inside", _is_inside_arena(), "pos=%s" % player.global_position)


func _is_inside_arena() -> bool:
	var position: Vector3 = player.global_position
	return absf(position.x) < 23.61 and absf(position.z) < 23.61 and position.y > -0.01
