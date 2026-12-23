extends "res://tests/test_harness.gd"
## Tests the Skyhold Fusion (Lightning + Force): bodies in the air that
## strike what is below, their limits, the three transformations, Anvil
## Cloud, Throne of Storms and the class line.
## Run with: tests/run_all.sh skyhold

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const SPOT: Vector3 = Vector3(0.0, 0.0, -3.0)
const IN_AIR: int = HordeBodies.Flag.FLYING | HordeBodies.Flag.HANGING

var sky: SkyholdRule:
	get:
		return SkyholdRule.find(player)


func _run_tests() -> void:
	await _test_rule()
	await _test_limits()
	await _test_updraft()
	await _test_hanging_stones()
	await _test_rising_ball()
	await _test_anvil_cloud()
	await _test_throne()
	await _test_class_line()


func _test_rule() -> void:
	section("Thundercloud")
	await _reset()
	var plain: int = _spawn_still(SPOT + Vector3(8.0, 0.0, 0.0))
	var under_plain: int = _spawn_still(SPOT + Vector3(8.8, 0.0, 0.0))
	var charged: int = _spawn_still(SPOT)
	var below: int = _spawn_still(SPOT + Vector3(0.8, 0.0, 0.0))
	horde.status.shock.shock(charged, 9.0, 5.0)
	for index: int in [plain, charged]:
		horde.bodies.hang(index, 3.0, 2.0)
	await frames(100)
	check("a Shocked enemy in the air strikes the one below", sky.strike_count >= 3 and sky.strike_count <= 6 and _loss(below) > 0.0, "%d strikes" % sky.strike_count)
	check("and shocks it, but is not discharged", horde.status.shock.is_shocked(below) and horde.status.shock.is_shocked(charged))
	check("one that is not Shocked does nothing", _loss(under_plain) == 0.0)
	await frames(90)
	var before: int = sky.strike_count
	await frames(60)
	check("on the floor it stops", sky.strike_count == before)
	await _reset()
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	knight.position = SPOT + Vector3(1.0, 0.0, 0.0)
	arena.add_child(knight)
	knight.get_node("AI").set_physics_process(false)
	charged = _spawn_still(SPOT)
	horde.status.shock.shock(charged, 9.0, 5.0)
	horde.bodies.hang(charged, 4.0, 2.0)
	await frames(100)
	check("a boss below is struck too", knight.health.get_ratio() < 1.0)
	knight.free()


func _test_limits() -> void:
	section("Limits")
	await _reset()
	var below: int = _spawn_still(SPOT)
	for n in 20:
		var index: int = _spawn_still(SPOT + Vector3(cos(n) * 1.5, 0.0, sin(n) * 1.5))
		horde.status.shock.shock(index, 9.0, 5.0)
		horde.bodies.hang(index, 3.0, 3.0)
	await frames(60)
	check("twelve strike at most", sky.get_piece_count() == 12, "%d" % sky.get_piece_count())
	sky.strike_count = 0
	await frames(60)
	check("one enemy is struck three times a second", sky.strike_count >= 2 and sky.strike_count <= 4 and _loss(below) > 0.0, "%d" % sky.strike_count)
	check("they count toward the forty", sky.room() == 20, "%d" % sky.room())
	for n in 40:
		_spawn_still(OPEN_GROUND + Vector3(n % 8 - 4.0, 0.0, n / 8 + 1.0))
	await frames(2)
	var bodies: LiftedBodies = LiftedBodies.new(player)
	check("no more than forty are lifted", bodies.take(OPEN_GROUND, 12.0, 35) == 20)


func _test_updraft() -> void:
	section("Updraft")
	await _reset()
	for n in 24:
		_spawn_still(OPEN_GROUND + Vector3.FORWARD.rotated(Vector3.UP, n) * (1.0 + n * 0.06))
	var brute: int = _spawn_brute(OPEN_GROUND + Vector3(1.6, 0.0, 0.0))
	var brute_serial: int = horde.agents.serials[brute]
	TrainingBuild.set_ability(player, &"kinetic_explosion", 3, 0, 0, true)
	check("the crowd goes up, fifteen at most", await _wait_for(func() -> bool: return _count_up(3.0) >= 12, 300), "%d up" % _count_up(3.0))
	for ability: Ability in player.loadout.get_abilities():
		ability.set_physics_process(false)
	check("a heavy one stays down", horde.agents.body_flags[horde.agents.find(brute_serial)] & HordeBodies.Flag.HANGING == 0)
	check("they strike whoever is below", await _wait_for(func() -> bool: return sky.strike_count > 3, 90))
	check("then they fall", await _wait_for(func() -> bool: return _count_up(1.0) == 0, 240))


func _test_hanging_stones() -> void:
	section("Hanging Stones")
	await _reset()
	TrainingBuild.set_ability(player, &"debris_storm", 3, 0, 0, true)
	var storm: DebrisStorm = player.loadout.get_abilities()[0] as DebrisStorm
	var crowd: Array[int] = []
	for n in 8:
		crowd.append(_spawn_still(OPEN_GROUND + Vector3(cos(n) * 2.0, 0.0, -9.0 + sin(n) * 2.0)))
	for n in 5:
		var stone: DebrisStorm.Stone = DebrisStorm.Stone.new()
		stone.position = player.global_position
		storm._stones.append(stone)
	# An enemy made in this tick is not found until the next.
	await frames(2)
	storm._fling(Vector3.FORWARD)
	await frames(40)
	check("the stones hang and count as pieces", sky.get_piece_count() == 5, "%d" % sky.get_piece_count())
	await frames(60)
	check("they strike what is below", sky.strike_count > 5, "%d strikes" % sky.strike_count)
	var before: float = _sum_loss(crowd)
	await frames(70)
	check("then they drop on it", _sum_loss(crowd) > before + 10.0 and sky.get_piece_count() == 0 and arena.find_children("*", "HangingStones", false, false).is_empty())


func _test_rising_ball() -> void:
	section("Rising Ball")
	await _reset()
	for n in 12:
		_spawn_still(OPEN_GROUND + Vector3(0.3 * (n % 3 - 1), 0.0, -5.0 - n * 0.5))
	TrainingBuild.set_ability(player, &"ball_lightning", 3, 0, 0, true)
	await _wait_for(func() -> bool: return not LightningBall.get_all(player).is_empty(), 200)
	remove_abilities()
	var ball: LightningBall = LightningBall.get_all(player)[0]
	ball.scatters = false
	ball.push(Vector3.FORWARD)
	check("it sweeps up the light ones it touches", await _wait_for(func() -> bool: return ball._cargo.size() >= 5, 120), "%d aboard" % ball._cargo.size())
	await frames(20)
	check("six at most, over the crowd", ball._cargo.size() <= 6 and _count_up(2.0) >= 4, "%d up" % _count_up(2.0))
	ball._bounce(ball.global_position, Vector3.FORWARD * 0.1)
	check("a wall makes them fall", ball._cargo.size() == 0)
	ball.queue_free()


func _test_anvil_cloud() -> void:
	section("Anvil Cloud")
	await _reset()
	for n in 16:
		_spawn_still(OPEN_GROUND + Vector3.FORWARD.rotated(Vector3.UP, n) * 5.0)
	give(&"anvil_cloud")
	check("ten go up into it", await _wait_for(func() -> bool: return _count_up(4.0) == 10, 900), "%d up" % _count_up(4.0))
	remove_abilities()
	var cloud: DriftingCloud = arena.find_children("*", "DriftingCloud", false, false)[0]
	Input.action_press("move_right")
	await frames(60)
	var way: Vector3 = player.velocity.normalized()
	var offset: Vector3 = cloud.global_position - player.global_position
	Input.action_release("move_right")
	check("it drifts behind the running player", offset.dot(way) < -1.5, "%.1f m" % offset.dot(way))
	check("then it falls", await _wait_for(func() -> bool: return _count_up(1.0) == 0, 400) and not is_instance_valid(cloud))


func _test_throne() -> void:
	section("Throne of Storms")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"throne_of_storms"))
	for n in 24:
		_spawn_still(OPEN_GROUND + Vector3.FORWARD.rotated(Vector3.UP, n) * (2.0 + n * 0.1))
	var watcher: int = _spawn_brute(OPEN_GROUND + Vector3(3.0, 0.0, 0.0))
	await frames(2)
	_press()
	await frames(50)
	var throne: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	check("the player rises 4 m", absf(player.global_position.y - 4.0) < 0.6, "%.1f m" % player.global_position.y)
	check("with twenty around them", throne.get_ring_size() == 20 and _count_up(1.0) == 20, "%d" % throne.get_ring_size())
	await frames(60)
	check("the ring strikes below", sky.strike_count > 5, "%d strikes" % sky.strike_count)
	var before: float = _loss(watcher)
	check("then all of it slams down", await _wait_for(func() -> bool: return not throne.is_aloft() and player.is_on_floor(), 160))
	await frames(2)
	check("and hurts who is there", _loss(watcher) > before + 30.0, "%.0f damage" % (_loss(watcher) - before))

	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"throne_of_storms"))
	watcher = _spawn_brute(OPEN_GROUND + Vector3(3.0, 0.0, 0.0))
	await frames(2)
	_press()
	await frames(130)
	check("alone up there, four bolts strike", _loss(watcher) > 90.0, "%.0f damage" % _loss(watcher))
	await frames(60)


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _reset()
		TrainingBuild.set_class(player, &"skybinder", tier)
		if tier == 1:
			check("Skybinder carries Throne of Storms", player.classes.get_display_name() == "Skybinder" and player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"throne_of_storms")
		var throne: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
		for n in 40:
			_spawn_still(OPEN_GROUND + Vector3.FORWARD.rotated(Vector3.UP, n) * (2.0 + n * 0.07))
		await frames(2)
		_press()
		await frames(130)
		check("tier %d: %s" % [tier, "more are swept in" if tier >= 3 else "twenty"], (throne.get_ring_size() > 20) == (tier >= 3) and throne.get_ring_size() <= 30, "%d" % throne.get_ring_size())
		if tier < 5:
			continue
		await frames(60)
		check("tier 5: still up after three seconds", throne.is_aloft())
		var from: Vector3 = player.global_position
		player.skills.press(SkillSlots.Slot.PRIMARY)
		check("a second press brings them down where the player aims", await _wait_for(func() -> bool: return player.is_on_floor(), 90) and player.global_position.distance_to(from) > 4.5, "%.1f m" % player.global_position.distance_to(from))
	var landed: Vector3 = player.global_position
	await frames(30)
	check("and there they stay", player.global_position.distance_to(landed) < 1.0, "%.1f m" % player.global_position.distance_to(landed))
	check("it ends as The Sky Itself", player.classes.get_display_name() == "The Sky Itself")
	await _reset()


func _count_up(height: float) -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(horde.agents.body_flags[index] & IN_AIR != 0 and horde.agents.positions[index].y > height)
	return count


func _sum_loss(crowd: Array[int]) -> float:
	var total: float = 0.0
	for index in crowd:
		total += _loss(index)
	return total


func _press() -> void:
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).make_ready()
	player.skills.press(SkillSlots.Slot.PRIMARY)


func _wait_for(is_done: Callable, most: int) -> bool:
	for n in most:
		if is_done.call():
			return true
		await physics_frame
	return is_done.call()


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _spawn_brute(at: Vector3) -> int:
	horde.spawn(1, at)
	var index: int = horde.get_count() - 1
	horde.agents.healths[index] = TOUGH
	horde.agents.max_healths[index] = TOUGH
	horde.agents.speeds[index] = 0.0
	return index


func _loss(index: int) -> float:
	return TOUGH - horde.agents.healths[index]


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"skyhold")
	player.traits.add(&"skyhold")
	await frames(2)
	await clear_horde()
	await place(OPEN_GROUND)
	await frames(75)
	sky.strike_count = 0
