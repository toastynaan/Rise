extends "res://tests/heavy_blow_harness.gd"
## Tests the Rebound Fusion (Force + Ki): the rally, the three
## transformations, Backboard, Home Run and the class line.
## Run with: tests/run_all.sh rebound

const FUSION: StringName = &"rebound"

var rally: ReboundRule


func _begin(class_id: StringName = &"", tier: int = 0) -> void:
	await _start(FUSION, class_id, tier)
	rally = ReboundRule.find(self)


func _run_tests() -> void:
	await _test_rally()
	await _test_missed()
	await _test_dead_ball()
	await _test_sparring_post()
	await _test_doubles_partner()
	await _test_smash()
	await _test_backboard()
	await _test_home_run()
	await _test_class_line()


func _test_rally() -> void:
	section("The rally")
	for n in 3:
		await _begin()
		var index: int = spawn_tough(OPEN_GROUND + _ahead() * 2.0)
		var returns: Array[int] = [0]
		rally.ended.connect(func(ball: ReboundBall) -> void: returns[0] = ball.returns)
		_strike([index], _ahead())
		await frames(4)
		check("a heavy blow makes a ball", rally.get_ball_count() == 1)
		check("it comes back five times, then drops", await _wait_for(func() -> bool: return rally.get_ball_count() == 0, 900) and returns[0] == 5, "%d" % returns[0])
	await _begin()
	for n in 6:
		_strike([spawn_tough(OPEN_GROUND + _around(n, 6, 2.0))], _around(n, 6, 1.0))
		await frames(3)
	check("three at once at most", rally.get_ball_count() == 3, "%d" % rally.get_ball_count())
	await _begin()
	var brute: int = _spawn_brute(OPEN_GROUND + _ahead() * 6.0)
	horde.bodies.hold(brute, 60.0)
	_strike([spawn_tough(OPEN_GROUND + _ahead() * 2.0)], _ahead())
	await frames(60)
	check("a heavy enemy is a wall", _lost(brute) > 0.0 and rally.return_count >= 1)
	_strike([brute], _ahead())
	await frames(3)
	check("but no ball", rally.get_balls().all(func(ball: ReboundBall) -> bool: return not ball.is_heavy))


func _test_missed() -> void:
	section("A missed ball")
	await _begin()
	var index: int = spawn_tough(OPEN_GROUND + _ahead() * 2.0)
	_strike([index], _ahead())
	await frames(4)
	await place(OPEN_GROUND - _ahead() * 9.0)
	check("it drops and lies there", await _wait_for(func() -> bool: return rally.get_ball_count() == 0, 200) and KiFloor.is_down(horde, 0) and rally.return_count == 0)
	await frames(200)
	check("it gets up again", not KiFloor.is_down(horde, 0) and horde.agents.throw_marks[0] == 0)


func _test_dead_ball() -> void:
	section("A ball whose enemy is dead")
	for n in 3:
		await _begin()
		var bursts: Array[int] = [0]
		var count: Callable = func(_place: Vector3, _serials: PackedInt32Array) -> void: bursts[0] += 1
		horde.status.ruptures.burst_hit.connect(count)
		var index: int = spawn_tough(OPEN_GROUND + _ahead() * 2.0)
		horde.status.ruptures.rupture(index, 20.0, 5.0)
		_strike([index], _ahead(), TOUGH * 10.0)
		await frames(20)
		check("it stays in play and does not burst yet", rally.get_ball_count() == 1 and rally.get_balls()[0].is_dead() and bursts[0] == 0)
		var director: DeathDirector = DeathDirector.find(self)
		var shown: int = director.full_deaths + director.cheap_deaths + director.minimal_deaths
		await _wait_for(func() -> bool: return rally.get_ball_count() == 0, 900)
		await frames(5)
		check("it bursts once when the rally ends, and falls", bursts[0] == 1 and director.full_deaths + director.cheap_deaths + director.minimal_deaths == shown + 1, "%d" % bursts[0])
		horde.status.ruptures.burst_hit.disconnect(count)


func _test_sparring_post() -> void:
	section("Sparring Post")
	await _begin()
	var card: Ability = _set_card(&"palm_strike")
	var boss: BigEnemy = _add_boss(OPEN_GROUND - _ahead() * 3.0)
	await frames(3)
	boss.set_physics_process(false)
	card._activate()
	await frames(3)
	check("the boss it strikes is the post", rally.get_post() != null and rally.get_post().get_boss() == boss)
	var before: float = boss.health.get_ratio()
	_strike([spawn_tough(OPEN_GROUND + _ahead() * 2.0)], _ahead())
	await frames(90)
	check("balls fly at it and come back", boss.health.get_ratio() < before and rally.return_count >= 2, "%d" % rally.return_count)
	await frames(260)
	check("for five seconds", rally.get_post() == null)
	boss.free()


func _test_doubles_partner() -> void:
	section("Doubles Partner")
	for n in 3:
		await _begin()
		var card: Ability = _set_card(&"afterimage")
		card.leave(OPEN_GROUND + _ahead() * 5.0)
		_strike([spawn_tough(OPEN_GROUND + _ahead() * 2.0)], _ahead())
		var hit: bool = await _wait_for(func() -> bool: return rally.image_count > 0, 60)
		check("an image plays the ball on to the player", hit and rally.get_balls()[0].returns == 1 and rally.get_balls()[0].leg == ReboundBall.Leg.BACK)


func _test_smash() -> void:
	section("Smash")
	for n in 3:
		await _begin()
		var card: Ability = _set_card(&"kinetic_explosion")
		var row: Array[int] = []
		for m in 6:
			row.append(spawn_tough(OPEN_GROUND + _ahead() * (7.0 + m * 0.8)))
		_strike([spawn_tough(OPEN_GROUND - _ahead() * 2.0)], -_ahead())
		await frames(3)
		card._cooldown_left = 0.0
		check("it waits for the ball", await _wait_for(func() -> bool: return rally.smash.is_valid(), 20))
		var driven: bool = await _wait_for(func() -> bool: return rally.get_ball_count() == 1 and rally.get_balls()[0].leg == ReboundBall.Leg.DRIVEN, 180)
		await _wait_for(func() -> bool: return rally.get_ball_count() == 0, 180)
		var hurt: int = row.filter(func(index: int) -> bool: return _lost(index) > 0.0).size()
		check("and drives it through the crowd", driven and hurt >= 5, "%d of 6" % hurt)
		check("then its cooldown runs", card._cooldown_left > 0.0)


func _test_backboard() -> void:
	section("Backboard")
	for n in 3:
		await _begin()
		var way: Vector3 = _ahead()
		for m in 5:
			_still(OPEN_GROUND + way * 6.0 + _around(m, 5, 1.0))
		give(&"backboard")
		player.loadout.get_abilities()[0]._cooldown_left = 0.0
		await _wait_for(func() -> bool: return not _find_all("BackboardPane").is_empty(), 60)
		player.loadout.get_abilities()[0]._cooldown_left = 100.0
		var pane: BackboardPane = _find_all("BackboardPane")[0]
		check("it stands behind the group", (pane.global_position - OPEN_GROUND).dot(way) > 7.0)
		var thrown: int = spawn_tough(OPEN_GROUND + way * 7.0)
		horde.bodies.force.throw(thrown, way * 11.0 + Vector3.UP * 4.0, 5.0, &"test")
		await _wait_for(func() -> bool: return pane.turned_count > 0, 60)
		await frames(60)
		check("a thrown body comes back to the player", pane.turned_count == 1 and horde.agents.positions[thrown].distance_to(player.global_position) < 4.0, "%.1f m" % horde.agents.positions[thrown].distance_to(player.global_position))
		check("it is gone after four seconds", await _wait_for(func() -> bool: return _find_all("BackboardPane").is_empty(), 240))


func _test_home_run() -> void:
	section("Home Run")
	for n in 3:
		await _begin()
		player.skills.equip(PRIMARY, player.ability_pool.find(&"home_run"))
		var near: int = spawn_tough(OPEN_GROUND + _ahead() * 2.5)
		horde.bodies.hold(near, 60.0)
		var far: int = _still(OPEN_GROUND + _ahead() * 8.0)
		await frames(2)
		_press()
		await frames(20)
		check("it winds up first", _lost(near) == 0.0)
		await frames(20)
		check("the light one flies", rally.get_ball_count() == 1 and _lost(near) > 0.0)
		var bounces: int = rally.get_balls()[0].bounces_left
		await _wait_for(func() -> bool: return rally.get_ball_count() == 0 or rally.get_balls()[0].bounces_left <= bounces - 2, 240)
		check("through the others, and off the walls", _lost(far) > 0.0 and (rally.get_ball_count() == 0 or rally.get_balls()[0].bounces_left <= bounces - 2))
		check("and it ends", await _wait_for(func() -> bool: return rally.get_ball_count() == 0, 500))
	await _begin()
	player.skills.equip(PRIMARY, player.ability_pool.find(&"home_run"))
	var brute: int = _spawn_brute(OPEN_GROUND + _ahead() * 2.5)
	horde.bodies.hold(brute, 60.0)
	for n in 5:
		spawn_tough(OPEN_GROUND + _ahead() * (4.5 + n * 0.6))
	await frames(2)
	_press()
	await frames(36)
	var flying: int = 0
	for index in horde.get_count():
		flying += 1 if horde.bodies.has(index, HordeBodies.Flag.FLYING) else 0
	check("a heavy one takes the blow and those behind it fly", _lost(brute) > 50.0 and flying >= 3 and rally.get_ball_count() == 0, "%d" % flying)


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _begin(&"rebound_fighter", tier)
		_strike([spawn_tough(OPEN_GROUND + _ahead() * 2.0)], _ahead())
		await frames(4)
		await place(OPEN_GROUND - _ahead() * 7.0)
		await _wait_for(func() -> bool: return rally.get_ball_count() == 0 or rally.return_count > 0, 240)
		check("tier %d: the ball finds the player: %s" % [tier, tier >= 3], (rally.return_count > 0) == (tier >= 3))
		await _begin(&"rebound_fighter", tier)
		var brute: int = _spawn_brute(OPEN_GROUND + _ahead() * 2.0)
		_still(OPEN_GROUND + _ahead() * 5.0)
		_strike([brute], _ahead())
		await frames(4)
		check("tier %d: a heavy one is a ball: %s" % [tier, tier == 5], (rally.get_ball_count() == 1) == (tier == 5))
		await frames(40)
	check("whoever it passes lies down", _lost(1) > 0.0)
	check("it ends as The Fist That Moves Mountains", player.classes.get_display_name() == "The Fist That Moves Mountains")
	check("it carries Home Run", player.skills.get_skill(PRIMARY).definition.id == &"home_run")
