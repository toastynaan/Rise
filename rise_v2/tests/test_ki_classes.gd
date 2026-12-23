extends "res://tests/void_harness.gd"
## Tests the Monk and the Shadowboxer: every class step, both class skills
## and Cloud Walk. The rest of the school is in test_ki.gd.
## Run with: tests/run_all.sh ki_classes

const KI_LEFTOVERS: Array[String] = ["SpiritFist", "HeavensPalm", "KiWaveFront", "KiBeam", "KiImages"]

var ki: KiRules
var _blows: Array[HeavyBlow] = []


func _run_tests() -> void:
	ki = KiRules.find(self)
	ki.heavy_landed.connect(func(blow: HeavyBlow) -> void: _blows.append(blow))
	await _test_earned()
	await _test_step_in()
	await _test_through_the_body()
	await _test_one_at_a_time()
	await _test_rising_dragon()
	await _test_every_breath()
	await _test_slip()
	await _test_late()
	await _test_never_stand_still()
	await _test_vanishing_fist()
	await _test_space_between()
	await _test_cloud_walk()
	await _test_pressed_in()


func _start(id: StringName, tier: int) -> void:
	await _reset()
	for kind in KI_LEFTOVERS:
		for node in _find_all(kind):
			node.free()
	if id != &"":
		TrainingBuild.set_class(player, id, tier)
	health.invulnerable = true
	health.set("_safe_until_tick", 0)
	health.set("_blocked_until_tick", 0)
	await frames(20)
	_blows.clear()


func _lost(index: int) -> float:
	return horde.agents.max_healths[index] - horde.agents.healths[index]


func _count_hurt() -> int:
	var count: int = 0
	for index in horde.get_count():
		if _lost(index) > 0.0:
			count += 1
	return count


func _count_with(kind: int) -> int:
	var count: int = 0
	for index in horde.get_count():
		if horde.status.has(index, kind):
			count += 1
	return count


func _count_down() -> int:
	var count: int = 0
	for index in horde.get_count():
		if KiFloor.is_down(horde, index):
			count += 1
	return count


## A heavy blow on one enemy.
func _strike(index: int, way: Vector3) -> void:
	var hit: HitInfo = _make_hit(1.0, Schools.School.KI)
	ki.open_blow(hit, player.global_position, way)
	horde.damage_agent(index, hit, way)


## Lets the swarm really strike the player, who cannot die of it.
func _open_player() -> void:
	health.max_health = 1000000.0
	health.heal(1000000.0)
	health.invulnerable = false


func _test_earned() -> void:
	section("The Ki classes are earned")
	await _start(&"", 0)
	give(&"flurry")
	upgrade(&"flurry", 5)
	level_up.picker = func(options: Array[ChoiceOption]) -> int:
		for index in options.size():
			var offer: ClassOffer = options[index].payload as ClassOffer
			if offer != null and offer.definition.schools.size() == 1:
				return index
		return 0
	while player.experience.level < EvolutionRules.LEVELS[0]:
		player.loadout.set_all_school_cards({Schools.School.KI: 6})
		player.experience.add(player.experience.get_needed_xp() - player.experience.current_xp)
		await frames(3)
	var now: ClassDefinition = player.classes.current
	check("level 10 and six Ki cards make a Ki class", now != null and now.id in [&"monk", &"shadowboxer"], player.classes.get_display_name())
	for id: StringName in [&"monk", &"shadowboxer"]:
		await _start(id, 5)
		var traits: int = 0
		for step in player.classes.current.steps:
			traits += 1 if player.traits.has(step.trait_name) else 0
		check("the %s has six steps, a skill and Cloud Walk" % id, traits == 6 and player.skills.get_skill(PRIMARY) != null and player.skills.get_skill(MOVEMENT).definition.id == &"cloud_walk", player.classes.get_display_name())


func _test_step_in() -> void:
	section("Step In")
	await _start(&"monk", 0)
	for n in 6:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -2.0 - n * 0.9)), 9.0)
	await frames(2)
	_strike(0, Vector3.FORWARD)
	await frames(30)
	check("standing still gives nothing", player.damage_log.get_amount(&"step_in") == 0.0)
	await frames(40)
	var ways: Array[Vector3] = []
	for n in 3:
		var way: Vector3 = SkillAim.get_flat_direction(player)
		ways.append(way)
		await _start(&"monk", 0)
		horde.bodies.hold(spawn_tough(OPEN_GROUND + way * 3.0), 9.0)
		await frames(2)
		var before: float = player.damage_log.get_amount(&"step_in")
		_strike(0, way)
		await frames(3)
		Input.action_press("move_forward")
		await frames(70)
		release_all()
		var free: int = 0
		for blow in _blows:
			free += 1 if blow.is_free else 0
		check("moving into the gap lands one free heavy blow", player.damage_log.get_amount(&"step_in") > before and free == 1, "%d free" % free)


func _test_through_the_body() -> void:
	section("Through the Body")
	for kind: int in [Status.Kind.BURNING, Status.Kind.CORRUPTED, Status.Kind.BLEEDING, Status.Kind.FROZEN]:
		await _start(&"monk", 1)
		for n in 4:
			horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(0.4 * n, 0.0, -2.0 - n)), 9.0)
		await frames(2)
		if kind == Status.Kind.BLEEDING:
			horde.wounds.open(0, 4)
		else:
			horde.status.apply(0, kind, 5.0, 0.5 if kind == Status.Kind.CORRUPTED else 10.0)
		_strike(0, Vector3.FORWARD)
		await frames(3)
		var got: int = 0
		for index in range(1, horde.get_count()):
			if horde.agents.wounds[index] == 1 or (kind != Status.Kind.BLEEDING and horde.status.has(index, kind)):
				got += 1
		check("state %d passes to two behind" % kind, got == 2, "%d" % got)


func _test_one_at_a_time() -> void:
	section("One at a Time")
	await _start(&"monk", 2)
	_open_player()
	for n in 24:
		spawn_tough(OPEN_GROUND + _around(n, 24, 1.4 + (n % 3) * 0.5))
	var most: int = 0
	var total: int = 0
	for n in 300:
		await physics_frame
		most = maxi(most, horde.strikes.get_winding().size())
		total += horde.strikes.get_winding().size()
	check("never more than four wind up at once", most <= 4 and total > 0, "%d at most" % most)

	await _start(&"monk", 3)
	_open_player()
	for n in 12:
		spawn_tough(OPEN_GROUND + _around(n, 12, 1.3))
	await _wait_for(func() -> bool: return not horde.strikes.get_winding().is_empty(), 200)
	await frames(4)
	var index: int = horde.strikes.get_winding()[0]
	_strike(index, Vector3.FORWARD)
	await frames(3)
	check("Broken Rhythm: the blow is cancelled and the enemy Ruptured", horde.status.has(index, Status.Kind.RUPTURED) and not horde.strikes.is_winding(index))


func _test_rising_dragon() -> void:
	section("Rising Dragon")
	for tier: int in [0, 4]:
		await _start(&"monk", tier)
		var goal: Vector3 = OPEN_GROUND + SkillAim.get_flat_direction(player) * 6.0
		for n in 8:
			spawn_tough(goal + _around(n, 8, 2.0))
		var brute: int = _spawn_brute(goal + Vector3(0.5, 0.0, 0.5))
		await frames(2)
		player.skills.press(PRIMARY)
		var most: int = 0
		for n in 24:
			await physics_frame
			var flying: int = 0
			for index in horde.get_count():
				flying += 1 if horde.bodies.has(index, HordeBodies.Flag.FLYING) else 0
			most = maxi(most, flying)
		check("tier %d: normal enemies are launched" % tier, most >= 7, "%d of 8" % most)
		check("a heavy one is hit, not launched", _lost(brute) > 0.0 and not horde.bodies.has(brute, HordeBodies.Flag.FLYING))
		var struck: int = _blows.size()
		await frames(70)
		if tier == 4:
			check("The Dragon Returns: the dive is a second heavy blow", _blows.size() > struck, "%d, then %d" % [struck, _blows.size()])
		check("the player is back on the floor", player.is_on_floor())


func _test_every_breath() -> void:
	section("Every Breath a Blow")
	await _start(&"monk", 5)
	await _hold_crowd(OPEN_GROUND, 6, 1.8)
	_use(&"flurry", 0, 0, 1)
	await frames(150)
	check("each punch is a heavy blow", _blows.size() >= 5, "%d" % _blows.size())


func _test_slip() -> void:
	section("Slip")
	for tier: int in [0, 3]:
		await _start(&"shadowboxer", tier)
		_open_player()
		for n in 10:
			spawn_tough(OPEN_GROUND + _around(n, 10, 1.4))
		var hits: int = 0
		var before: float = player.damage_log.get_amount(&"slip")
		for n in 240:
			health.block_damage_for(0.2)
			await physics_frame
		hits = roundi((player.damage_log.get_amount(&"slip") - before) / maxf(ki.make_hit(&"slip", ki.get_punch_damage()).damage, 0.1))
		check("tier %d: misses hit other enemies, at most four a second" % tier, hits >= 4 and hits <= 18, "%d in four seconds" % hits)
		check("Crossed Blows only from Epic", (_count_with(Status.Kind.RUPTURED) > 0) == (tier == 3))


func _test_late() -> void:
	section("Half a Beat Late")
	await _start(&"shadowboxer", 1)
	_open_player()
	var plain: int = spawn_tough(OPEN_GROUND + Vector3(1.0, 0.0, 0.0))
	var burning: int = spawn_tough(OPEN_GROUND + Vector3(-1.0, 0.0, 0.0))
	horde.status.apply(burning, Status.Kind.BURNING, 30.0, 1.0)
	var longest: Array[int] = [0, 0]
	var now: Array[int] = [0, 0]
	# Not longer: in time a blow passes the fire on to the plain one.
	for n in 180:
		await physics_frame
		for who in 2:
			now[who] = now[who] + 1 if horde.strikes.is_winding([plain, burning][who]) else 0
			longest[who] = maxi(longest[who], now[who])
	check("an enemy with a state winds up much longer", longest[0] > 0 and longest[1] > longest[0] * 1.8, "%d and %d ticks" % longest)
	var boss: BigEnemy = _add_boss(FAR_AWAY)
	await frames(2)
	check("a boss without a state is not late", boss.claim_delay() == 0.0)
	boss.status.put(Status.Kind.BURNING, 5.0, 1.0)
	check("one with a state is, by half as much", is_equal_approx(boss.claim_delay(), 0.2))
	boss.free()


func _test_never_stand_still() -> void:
	section("Never Stand Still")
	await _start(&"shadowboxer", 2)
	for n in 16:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + SkillAim.get_flat_direction(player) * (2.0 + n) + SkillAim.get_flat_direction(player).cross(Vector3.UP) * 1.3), 20.0)
	await frames(60)
	check("standing still jabs nobody", _count_hurt() == 0)
	Input.action_press("move_forward")
	await frames(110)
	release_all()
	check("running jabs those it passes, five a second", _count_hurt() >= 5 and _count_hurt() <= 11, "%d" % _count_hurt())

	await _start(&"shadowboxer", 2)
	for n in 60:
		spawn_tough(OPEN_GROUND + _around(n, 20, 1.2 + n / 20 * 0.7))
	await frames(60)
	Input.action_press("move_forward")
	await frames(120)
	release_all()
	check("held up by a crowd it still jabs", _count_hurt() >= 6, "%d" % _count_hurt())


func _test_vanishing_fist() -> void:
	section("Vanishing Fist")
	for tier: int in [0, 4]:
		await _start(&"shadowboxer", tier)
		await _hold_crowd(OPEN_GROUND, 26, 5.0)
		var body: Node3D = player.get_node("VisualRoot")
		player.skills.press(PRIMARY)
		await frames(20)
		check("tier %d: the player is gone" % tier, not body.visible and health.is_safe())
		await frames(50)
		check("twenty enemies are struck", _count_hurt() >= 20 and _count_hurt() <= 24, "%d" % _count_hurt())
		check("five are Ruptured", _count_with(Status.Kind.RUPTURED) == 5, "%d" % _count_with(Status.Kind.RUPTURED))
		check("the player is back", body.visible)
		var images: int = KiImages.of(self).get_images().size()
		check("Eight Shadows only from Legendary", images == (8 if tier == 4 else 0), "%d" % images)

	await _start(&"shadowboxer", 0)
	var boss: BigEnemy = _add_boss(OPEN_GROUND + Vector3(0.0, 0.0, -5.0))
	await frames(3)
	player.skills.press(PRIMARY)
	await frames(75)
	check("a lone boss takes ten strikes", _blows.size() == 10, "%d" % _blows.size())
	boss.free()


func _test_space_between() -> void:
	section("The Space Between Blows")
	await _start(&"shadowboxer", 5)
	_open_player()
	for n in 6:
		horde.strikes.note_miss(null)
	await frames(2)
	health.damaged.emit(1.0)
	for n in 6:
		horde.strikes.note_miss(null)
	await frames(2)
	check("a hit in between starts the count again", horde.tempo == 1.0)
	for n in 4:
		horde.strikes.note_miss(null)
	await frames(2)
	check("ten misses in a row slow the swarm, and bosses half as much", horde.tempo < 0.3 and EnemyAttacks.tempo > 0.5 and EnemyAttacks.tempo < 0.7)
	await frames(100)
	check("it ends", horde.tempo == 1.0 and EnemyAttacks.tempo == 1.0)
	for n in 12:
		horde.strikes.note_miss(null)
	await frames(2)
	check("and does not come again at once", horde.tempo == 1.0)


func _test_cloud_walk() -> void:
	section("Cloud Walk")
	for n in 3:
		await _start(&"monk", 0)
		var way: Vector3 = SkillAim.get_flat_direction(player)
		for i in 75:
			spawn_tough(OPEN_GROUND + way * (1.5 + i * 0.3) + way.cross(Vector3.UP) * (float(i % 5) - 2.0) * 0.8)
		await frames(2)
		_open_player()
		var before: float = health.get_current_health()
		Input.action_press("move_forward")
		player.skills.press(MOVEMENT)
		var highest: float = 0.0
		var down: int = 0
		for i in 80:
			await physics_frame
			highest = maxf(highest, player.global_position.y)
			down = maxi(down, _count_down())
		check("the player runs over their heads", highest > 1.6 and highest < 2.4, "%.1f m up" % highest)
		check("those stepped on are knocked down", down >= 4, "%d" % down)
		check("nobody on the floor can hit the player", health.get_current_health() >= before)
		check("the landing is a heavy blow", await _wait_for(func() -> bool: return not _blows.is_empty(), 90))
		release_all()
	await _start(&"monk", 0)
	var from: Vector3 = player.global_position
	Input.action_press("move_forward")
	player.skills.press(MOVEMENT)
	await frames(10)
	release_all()
	await _wait_for(func() -> bool: return player.is_on_floor(), 120)
	check("with nobody below it is one long leap", player.global_position.distance_to(from) > 7.0, "%.1f m" % player.global_position.distance_to(from))
	check("ground attacks reach the player again", not EnemyAttacks.passes_under)


## Two hundred enemies press in on a player who does not move. What the
## school's safety is worth: health lost with it and without it.
func _test_pressed_in() -> void:
	section("Pressed in from all sides")
	var lost: Array[float] = []
	for id: StringName in [&"", &"monk"]:
		await _start(id, 2 if id != &"" else 0)
		if id != &"":
			_use(&"flurry", 3, 0, 15)
			_use(&"ki_wave", 2, 1, 10)
		for n in 200:
			horde.spawn(0, OPEN_GROUND + _around(n, 24, 2.0 + n / 24 * 0.8))
			horde.agents.max_healths[n] = 400.0
			horde.agents.healths[n] = 400.0
		await frames(30)
		_open_player()
		var hurt: Array[float] = [0.0]
		var note: Callable = func(amount: float) -> void: hurt[0] += amount
		health.damaged.connect(note)
		await frames(480)
		health.damaged.disconnect(note)
		lost.append(hurt[0])
	check("the Monk takes less than half as much", lost[1] < lost[0] * 0.5, "%.0f with nothing, %.0f as a Monk, in 8 s" % lost)
