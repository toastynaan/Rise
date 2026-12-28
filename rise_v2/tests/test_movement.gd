extends "res://tests/test_harness.gd"
## Tests for the moves that take skill, and for the rules that keep them in
## bounds: speed always fades, and a jump always covers the same distance.
## Sliding down hills is in test_slide.gd.
## Run with: tests/run_all.sh movement
##
## It runs on a long flat floor of its own, high above the arena.

const FLOOR_Y: float = 60.0
const RUN_SPEED: float = 7.5

## The moves done since the last _stand().
var _moves: Array[PlayerTech.Move] = []

@onready var _feel: MovementFeel = MovementFeel.get_feel()


func _run_tests() -> void:
	silence_abilities()
	await clear_horde()
	_add_body(Vector3(0.0, FLOOR_Y - 0.5, 0.0), _make_box(Vector3(30.0, 1.0, 900.0)))
	player.tech.done.connect(func(move: PlayerTech.Move, _place: Vector3, _way: Vector3) -> void: _moves.append(move))
	await _test_jump()
	await _test_dash()
	await _test_clean_landing()
	await _test_hopping()
	await _test_chain()
	await _test_corners()
	await _test_steps()
	await _test_held_slide()
	await _test_wall_slide()
	_test_camera()
	await _test_cards()
	await _test_falling_out()


func _test_jump() -> void:
	section("A soft peak")
	for speed: float in [RUN_SPEED, 18.0]:
		var tapped: Vector2 = await _jump_at(speed, false)
		var held: Vector2 = await _jump_at(speed, true)
		check("a held jump is as long as a tapped one, at %.1f m/s" % speed, absf(tapped.x - held.x) < 0.15, "%.2f and %.2f m" % [tapped.x, held.x])
		check("and hangs at the top", held.y > tapped.y + 0.005, "%.3f and %.3f m high" % [tapped.y, held.y])


## Jumps out of a slide. How far it went, and how high.
func _jump_at(speed: float, is_held: bool) -> Vector2:
	await _run_up(speed)
	_jump()
	if is_held:
		Input.action_press("jump")
	while player.is_on_floor():
		await physics_frame
	var from: float = player.global_position.z
	var top: float = 0.0
	while not player.is_on_floor():
		top = maxf(top, player.global_position.y - FLOOR_Y)
		await physics_frame
	return Vector2(from - player.global_position.z, top)


func _test_dash() -> void:
	section("Dash into a slide")
	give(&"dash")
	var from_run: Vector2 = await _dash_at(0.0)
	check("it starts at the limit", from_run.x < _feel.dash_slide_speed + 0.1 and from_run.x > _feel.dash_slide_speed - 1.0, "%.1f m/s" % from_run.x)
	check("and carries about 37 m", absf(from_run.y - 37.0) < 3.0, "%.1f m" % from_run.y)
	check("it is told once", _moves.count(PlayerTech.Move.DASH_SLIDE) == 1 and _moves.size() == 1)
	var from_hill: Vector2 = await _dash_at(25.0)
	check("a faster player loses nothing", from_hill.x > 24.0, "%.1f m/s" % from_hill.x)


## Dashes with slide held, sliding at `speed` or running. The speed after the
## dash, and how far it carries until the player is back to running.
func _dash_at(speed: float) -> Vector2:
	await _run_up(speed)
	player.slide.press()
	var dash: ManualSkill = player.skills.get_skill(SkillSlots.Slot.MOVEMENT)
	dash.make_ready()
	dash.press()
	await physics_frame
	await physics_frame
	while player.skills.is_skill_moving():
		await physics_frame
	await physics_frame
	var start: float = player.global_position.z
	var first: float = player.slide.get_speed()
	while player.slide.get_speed() > RUN_SPEED:
		await physics_frame
	return Vector2(first, start - player.global_position.z)


func _test_clean_landing() -> void:
	section("Clean landings")
	var held: float = await _land(-1)
	check("holding the key gives nothing", not PlayerTech.Move.CLEAN_LANDING in _moves, "%.1f m/s" % held)
	var early: float = await _land(5)
	check("a press just before landing gives speed", _moves.count(PlayerTech.Move.CLEAN_LANDING) == 1 and early > held + 1.0, "%.1f m/s" % early)
	await _land(20)
	check("a press long before does not", not PlayerTech.Move.CLEAN_LANDING in _moves)


## Hops at 13 m/s and presses slide so many ticks before the landing, or
## holds it all the way with -1. The speed just after the landing.
func _land(ticks_before: int) -> float:
	await _run_up(13.0)
	_jump()
	await frames(3)
	if ticks_before >= 0:
		player.slide.release()
	# A jump takes 41 ticks.
	await frames(39 - ticks_before)
	player.slide.press()
	while not player.is_on_floor():
		await physics_frame
	await frames(3)
	return player.slide.get_speed()


## From 20 m/s, with the key held all the time.
func _test_hopping() -> void:
	section("Hopping over flat ground")
	for run_speed: float in [RUN_SPEED, _feel.top_run_speed]:
		player.stats.set_bonus(&"test", PlayerStats.Bonus.RUN_SPEED, run_speed / RUN_SPEED - 1.0)
		await _run_up(20.0)
		var ticks: int = 0
		while player.get_horizontal_speed() > run_speed + 0.1 and ticks < 1200:
			if player.is_on_floor():
				_jump()
			await physics_frame
			ticks += 1
		check("20 m/s are gone within ten seconds, running at %.1f" % run_speed, ticks > 180 and ticks < 600, "%.1f s, %d hops" % [ticks / 60.0, _moves.count(PlayerTech.Move.SLIDE_HOP)])
	player.stats.set_bonus(&"test", PlayerStats.Bonus.RUN_SPEED, 0.0)


## Hops on for 40 seconds and lands clean every time.
func _test_chain() -> void:
	section("Clean landings without end, on the flat")
	await _run_up(14.0)
	Input.action_press("jump")
	var back_after: float = -1.0
	var top_speed: float = 0.0
	for tick in 60 * 40:
		if player.is_on_floor():
			_jump()
		var is_near_ground: bool = player.global_position.y < FLOOR_Y + 0.6 and player.velocity.y <= 0.0
		if is_near_ground:
			player.slide.press()
		else:
			player.slide.release()
		await physics_frame
		top_speed = maxf(top_speed, player.get_horizontal_speed())
		if player.get_horizontal_speed() < RUN_SPEED + 0.2:
			back_after = tick / 60.0
			break
	check("every landing was clean", _moves.count(PlayerTech.Move.CLEAN_LANDING) > back_after, "%d landings" % _moves.count(PlayerTech.Move.CLEAN_LANDING))
	check("the speed still fades to a run", back_after > 0.0 and top_speed < 18.0, "%.1f s, at most %.1f m/s" % [back_after, top_speed])


func _test_corners() -> void:
	section("Corners")
	for speed: float in [RUN_SPEED, 12.0]:
		var edge: Vector2 = await _hit_trunk(0.65, speed)
		check("the edge of a trunk lets the player past, at %.1f m/s" % speed, edge.y > 2.0 and edge.x > speed - 2.0, "%.1f m/s, %.1f m past" % [edge.x, edge.y])
	var square: Vector2 = await _hit_trunk(0.0, 12.0)
	check("a square hit stops them", square.y < 0.0 and square.x < 1.0, "%.1f m/s" % square.x)


## Moves at a trunk that stands this far to the side. The speed half a second
## later, and how far past the trunk that is.
func _hit_trunk(offset: float, speed: float) -> Vector2:
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.55
	shape.height = 8.0
	await _run_up(speed)
	var place: Vector3 = player.global_position + Vector3(offset, 4.0, -1.5)
	var trunk: Node3D = _add_body(place, shape)
	await frames(30)
	var result: Vector2 = Vector2(player.get_horizontal_speed(), place.z - player.global_position.z)
	trunk.queue_free()
	return result


func _test_steps() -> void:
	section("Low things")
	for height: float in [0.2, 0.45]:
		var run: Vector2 = await _run_over(height, RUN_SPEED)
		check("%.2f m is stepped onto at a run" % height, run.y > 1.0 and run.x > RUN_SPEED - 0.5, "at least %.1f m/s" % run.x)
		# A slide loses 2 m/s in this time by itself.
		var fast: Vector2 = await _run_over(height, 12.0)
		check("and in a slide", fast.y > 1.0 and fast.x > 9.5, "at least %.1f m/s" % fast.x)
	var wall: Vector2 = await _run_over(0.7, RUN_SPEED)
	check("0.7 m is a wall", wall.y < 0.0)


## Runs at a long block of this height. The lowest speed on the way, and how
## far past its edge the player is after half a second.
func _run_over(height: float, speed: float) -> Vector2:
	await _run_up(speed)
	var edge: float = player.global_position.z - 1.5
	var block: Node3D = _add_body(Vector3(0.0, FLOOR_Y + height * 0.5, edge - 10.0), _make_box(Vector3(30.0, height, 20.0)))
	var least: float = INF
	for tick in 30:
		await physics_frame
		least = minf(least, player.get_horizontal_speed())
	block.queue_free()
	return Vector2(least, edge - player.global_position.z)


func _test_held_slide() -> void:
	section("The slide key held down on the flat")
	await _run_up(0.0)
	player.slide.press()
	await frames(240)
	var starts: int = 0
	var was_sliding: bool = player.slide.is_sliding
	for tick in 120:
		await physics_frame
		if player.slide.is_sliding and not was_sliding:
			starts += 1
		was_sliding = player.slide.is_sliding
	check("the slide runs out once, and the player runs on", starts == 0 and player.get_horizontal_speed() > RUN_SPEED - 0.1, "%d new starts, %.1f m/s" % [starts, player.get_horizontal_speed()])
	player.slide.release()


## The slope presses the player into the wall all the time.
func _test_wall_slide() -> void:
	section("Sliding along a wall at the foot of a slope")
	var slope: Node3D = _add_body(Vector3(0.0, FLOOR_Y + 1.0, 300.0), _make_box(Vector3(40.0, 1.0, 600.0)))
	slope.rotation.z = -deg_to_rad(15.0)
	var wall: Node3D = _add_body(Vector3(4.0, FLOOR_Y + 5.0, 300.0), _make_box(Vector3(1.0, 10.0, 600.0)))
	await _run_up(0.0)
	player.global_position.y += 3.5
	await frames(20)
	player.slide.press()
	player.slide.carry(Vector3.FORWARD * 15.0)
	await frames(40)
	var last_speed: float = 0.0
	var worst: float = 0.0
	for tick in 60:
		var before: Vector3 = player.global_position
		await physics_frame
		var speed: float = (player.global_position - before).slide(Vector3.UP).length() * 60.0
		if tick > 0:
			worst = maxf(worst, absf(speed - last_speed))
		last_speed = speed
	check("the speed never jumps", worst < 0.6 and last_speed > 8.0, "at most %.2f m/s in a tick, %.1f m/s left" % [worst, last_speed])
	player.slide.release()
	slope.queue_free()
	wall.queue_free()


## At 20 m/s, with frames that take 8 to 33 ms.
func _test_camera() -> void:
	section("The camera at an uneven frame rate")
	var rig: CameraRig = player.get_node("CameraPivot")
	var goal: float = 0.0
	var place: float = 0.0
	var lags: Array[float] = []
	for frame in 200:
		var delta: float = [0.008, 0.017, 0.008, 0.033][frame % 4]
		var before: float = goal
		goal += 20.0 * delta
		place = rig._chase(place, before, goal, rig.follow_speed, delta)
		if frame > 100:
			lags.append(goal - place)
	check("it trails by the same distance in every frame", lags.max() - lags.min() < 0.01, "%.2f to %.2f m" % [lags.min(), lags.max()])


func _test_cards() -> void:
	section("Cards wait")
	var screen: ChoiceScreen = get_tree().get_first_node_in_group(ChoiceScreen.GROUP)
	level_up.picker = Callable()
	await _run_up(0.0)
	_jump()
	await frames(5)
	level_up.offer_chest()
	player.rewards.offer_lesson()
	await frames(10)
	check("not in the middle of a jump", not screen.visible and not player.is_on_floor())
	level_up.set_owed(PlayerSnapshot.save(player)["owed"])
	var owed: Dictionary = level_up.get_owed()
	check("leaving the floor now keeps the questions", owed["chests"] == 1 and owed["rewards"].size() == 1 and owed["rewards"][0]["values"].size() == 2)
	while not player.is_on_floor():
		await physics_frame
	await frames(2)
	check("but right after it", screen.visible)
	level_up.set_owed({"levels": 0, "chests": 0, "rewards": []})
	screen.answered.emit(ChoiceAnswer.pick(0))


## Runs on the flat floor. Above running speed the player slides that fast.
func _run_up(speed: float) -> void:
	player.slide.release()
	player.slide.cancel()
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(0.0, -0.4)
	await place(Vector3(0.0, FLOOR_Y + 0.1, 430.0))
	await frames(15)
	Input.action_press("move_forward")
	await frames(20)
	_moves.clear()
	if speed > RUN_SPEED:
		player.slide.press()
		player.slide.carry(Vector3.FORWARD * speed)
		await physics_frame


func _jump() -> void:
	(player.get_node("Jump") as PlayerJump).request()


func _make_box(size: Vector3) -> BoxShape3D:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	return box


func _add_body(at: Vector3, shape: Shape3D) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	body.position = at
	arena.add_child(body)
	return body


func _test_falling_out() -> void:
	section("Out of the level")
	await place(Vector3(0.0, 0.1, 3.0))
	await frames(90)
	var from: Vector3 = player.global_position
	health.invulnerable = false
	health.heal(1000.0)
	player.global_position = from + Vector3.DOWN * 30.0
	await frames(20)
	var lost: float = 1.0 - health.get_ratio()
	check("who falls out is back where they stood", player.global_position.distance_to(from) < 1.0, "%.1f m away" % player.global_position.distance_to(from))
	check("and has lost some health", lost > 0.05 and lost < 0.15, "%.0f%%" % (lost * 100.0))
	health.invulnerable = true
	health.heal(1000.0)
