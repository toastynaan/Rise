extends "res://tests/test_movement.gd"
## Tests for jumps in the air: kicks off walls, hops off heads and extra
## jumps. Which one a press does, and the limits that keep the swarm
## dangerous.
## Run with: tests/run_all.sh air_moves

## Where the swarm of the tests stands, on the floor of the arena.
const CROWD: Vector3 = Vector3(0.0, 0.0, 3.0)

var _jumping: PlayerJump:
	get:
		return player.get_node("Jump")


func _run_tests() -> void:
	silence_abilities()
	await clear_horde()
	_add_body(Vector3(0.0, FLOOR_Y - 0.5, 0.0), _make_box(Vector3(30.0, 1.0, 900.0)))
	player.tech.done.connect(func(move: PlayerTech.Move, _place: Vector3, _way: Vector3) -> void: _moves.append(move))
	await _test_order()
	await _test_hops()
	await _test_kick()
	await _test_ladder()
	await _test_extra_jumps()
	await _test_early_press()


func _test_order() -> void:
	section("One press does one thing")
	_jumping.extra_jumps = 1
	var foe: int = await _add_foe(CROWD)
	var wall: Node3D = _add_body(CROWD + Vector3(1.2, 4.0, 0.0), _make_box(Vector3(1.0, 8.0, 4.0)))
	await _fall_on(foe)
	check("beside a wall it kicks off", _moves == [PlayerTech.Move.KICK_OFF])
	wall.queue_free()
	await _fall_on(foe)
	check("above a head it hops", _moves == [PlayerTech.Move.HEAD_HOP])
	check("and knocks the enemy down", horde.bodies.has(foe, HordeBodies.Flag.DOWN) and horde.get_agent_health(foe) > 0.0)
	await _fall_on(foe)
	check("with neither it is an extra jump", _moves == [PlayerTech.Move.AIR_JUMP])
	_jumping.extra_jumps = 0
	await _fall_on(foe)
	check("and without one of those nothing", _moves.is_empty() and player.velocity.y < 0.0)


func _test_hops() -> void:
	section("Hops in a row")
	await clear_horde()
	var foes: Array[int] = []
	for n in _feel.head_hop_shares.size() + 1:
		foes.append(await _add_foe(CROWD + Vector3(3.0 * n - 9.0, 0.0, 0.0)))
	var heights: Array[float] = []
	for foe in foes:
		heights.append(await _fall_on(foe, heights.is_empty()))
	var is_right: bool = true
	for n in _feel.head_hop_shares.size():
		is_right = is_right and absf(heights[n] - _feel.jump_height * _feel.head_hop_shares[n]) < 0.05
	check("each is lower than the last", is_right, "%.2f m, then %.2f, %.2f, %.2f" % [heights[0], heights[1], heights[2], heights[3]])
	check("and the row ends", heights[-1] == 0.0)
	await clear_horde()
	var foe: int = await _add_foe(CROWD)
	await _stand_for(2)
	check("a touch of the ground does not start it over", await _fall_on(foe, false) == 0.0)
	await _stand_for(roundi(_feel.head_hop_rest * Engine.physics_ticks_per_second))
	var again: float = await _fall_on(foe, false)
	check("a moment on it does", absf(again - heights[0]) < 0.05, "%.2f m" % again)
	await clear_horde()


func _test_kick() -> void:
	section("Kicks")
	var back: Vector3 = await _kick_at(15.0, "move_forward")
	check("a kick after a square hit gives the speed back", back.z > 13.5 and back.z < 15.0, "%.1f m/s" % back.length())
	var aside: Vector3 = await _kick_at(15.0, "move_right")
	check("steering turns it", aside.x > 13.0, "%.1f m/s to the side" % aside.x)
	var slow: Vector3 = await _kick_at(RUN_SPEED, "move_forward")
	check("it adds nothing to a run", absf(slow.length() - RUN_SPEED) < 0.1, "%.1f m/s" % slow.length())


## Jumps straight into a wall, steers with this key and kicks off a moment
## later. The speed over the ground after it.
func _kick_at(speed: float, key: String) -> Vector3:
	await _run_up(speed)
	player.slide.release()
	var wall: Node3D = _add_body(player.global_position + Vector3(0.0, 4.0, -4.0), _make_box(Vector3(20.0, 10.0, 1.0)))
	_jump()
	for tick in 60:
		await physics_frame
		if player.is_on_wall():
			break
	Input.action_release("move_forward")
	Input.action_press(key)
	await frames(5)
	_jump()
	await frames(6)
	wall.queue_free()
	release_all()
	return player.velocity.slide(Vector3.UP)


func _test_ladder() -> void:
	section("Two walls are no ladder")
	var walls: Array[Node3D] = []
	for side: float in [-2.5, 2.5]:
		walls.append(_add_body(Vector3(side, FLOOR_Y + 6.0, 430.0), _make_box(Vector3(1.0, 12.0, 20.0))))
	await _run_up(0.0)
	release_all()
	var top: float = 0.0
	_jump()
	for tick in 240:
		var key: String = "move_right"
		if _moves.count(PlayerTech.Move.KICK_OFF) % 2 == 1:
			key = "move_left"
		release_all()
		Input.action_press(key)
		if not player.is_on_floor():
			_jump()
		await physics_frame
		top = maxf(top, player.global_position.y - FLOOR_Y)
		if tick > 10 and player.is_on_floor():
			break
	check("kicks reach a height and no more", top > 2.5 and top < _feel.kick_ceiling + 0.2, "%.1f m after %d kicks" % [top, _moves.count(PlayerTech.Move.KICK_OFF)])
	for wall in walls:
		wall.queue_free()
	release_all()


func _test_extra_jumps() -> void:
	section("Extra jumps")
	_jumping.extra_jumps = 2
	await _run_up(RUN_SPEED)
	_jump()
	for n in 4:
		await frames(12)
		if n == 0:
			Input.action_release("move_forward")
			Input.action_press("move_right")
		_jump()
	check("two and no more", _moves.count(PlayerTech.Move.AIR_JUMP) == 2)
	check("the first turned the player", player.velocity.x > RUN_SPEED - 0.1, "%.1f m/s to the side" % player.velocity.x)
	while not player.is_on_floor():
		await physics_frame
	await frames(2)
	_moves.clear()
	_jump()
	await frames(12)
	_jump()
	await frames(2)
	check("the ground gives them back", _moves == [PlayerTech.Move.AIR_JUMP])


func _test_early_press() -> void:
	section("A press just before landing")
	await _run_up(RUN_SPEED)
	_jump()
	# A jump takes 41 ticks.
	await frames(37)
	check("the player is still in the air", not player.is_on_floor())
	_jump()
	await frames(10)
	check("it is a jump off the ground", _moves.is_empty() and player.velocity.y > 0.0, "%.1f m up" % (player.global_position.y - FLOOR_Y))
	_jumping.extra_jumps = 0

	section("Between two ticks")
	give(&"dash")
	await _run_up(RUN_SPEED)
	player.skills.press(SkillSlots.Slot.MOVEMENT)
	await frames(2)
	_jump()
	await frames(14)
	check("a press early in a dash counts after it", player.velocity.y > 0.0, "%.1f m up" % (player.global_position.y - FLOOR_Y))
	await _run_up(14.0)
	_jump()
	await frames(30)
	player.velocity.y = 10.0
	await frames(2)
	check("a bounce from outside lifts a player who coasts", player.velocity.y > 8.0, "%.1f m/s" % player.velocity.y)


## Lets the player fall past the head of an enemy and presses jump there. How
## high they go up from there, in meters. 0 if the press did nothing.
func _fall_on(foe: int, from_ground: bool = true) -> float:
	if from_ground:
		await _stand_for(20)
	var type: EnemyType = horde.enemy_types[horde.agents.type_ids[foe]]
	player.global_position = horde.get_agent_position(foe) + Vector3.UP * (MannequinSpec.BODY_HEIGHT * type.body_scale + 1.2)
	player.velocity = Vector3.ZERO
	_moves.clear()
	# Long enough that it is no jump off the ground any more.
	await frames(10)
	_jump()
	await physics_frame
	await physics_frame
	# An unused press still waits, and would hop off the next enemy that comes.
	_jumping._buffer_left = 0.0
	var speed: float = maxf(player.velocity.y, 0.0)
	if speed > 0.0:
		speed += _feel.gravity / Engine.physics_ticks_per_second
	return speed * speed / (2.0 * _feel.gravity)


## Stands on the ground beside the crowd for this many ticks, and no longer.
func _stand_for(ticks: int) -> void:
	await place(CROWD + Vector3(0.0, 0.1, 9.0))
	while not player.is_on_floor():
		await physics_frame
	await frames(ticks)


## A Crawler that stands still and cannot be killed.
func _add_foe(at: Vector3) -> int:
	var foe: int = spawn_tough(at)
	horde.bodies.hold(foe, 1000.0)
	await physics_frame
	return foe
