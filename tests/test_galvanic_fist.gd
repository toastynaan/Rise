extends "res://tests/ki_fist_harness.gd"
## Tests the Galvanic Fist Fusion (Ki + Lightning): the punches the crowd
## copies and their limits, the three transformations, Thunder Kata, One-Inch
## Punch and the class line.
## Run with: tests/run_all.sh galvanic_fist

var rule: GalvanicFistRule


func _run_tests() -> void:
	await _test_copy()
	await _test_limits()
	await _test_big_ones()
	await _test_second_teacher()
	await _test_speed_bag()
	await _test_call_and_answer()
	await _test_kata()
	await _test_one_inch_punch()
	await _test_class_line()


func _start(class_id: StringName = &"", tier: int = 0) -> void:
	await _begin(&"galvanic_fist", class_id, tier)
	rule = GalvanicFistRule.find(self)
	rule.copied_count = 0
	rule._boss_ticks.clear()
	await frames(62)


func _test_copy() -> void:
	section("They punch as the player does")
	for n in 3:
		await _start()
		var struck: Foe = _still(2.0)
		var puncher: Foe = _still(6.0, 1.5)
		var before: Foe = _still(7.4, 1.5)
		var behind: Foe = _still(4.8, 1.5)
		_shock(puncher)
		var arcs: float = player.damage_log.get_amount(&"arcs")
		await _heavy([struck])
		check("the one before it takes half the blow", is_equal_approx(_lost(before), BLOW * 0.5), "%.1f" % _lost(before))
		check("the one behind it takes nothing", _lost(behind) == 0.0)
		check("its charge is gone and it is numb", not _is_shocked(puncher) and horde.status.shock.is_numb(puncher.get_index()))
		check("without an arc", _lost(puncher) == 0.0 and player.damage_log.get_amount(&"arcs") == arcs)


func _test_limits() -> void:
	section("Limits")
	await _start()
	var struck: Foe = _still(1.5)
	for n in 20:
		_shock(_still(4.0 + floorf(n / 5.0) * 1.2, (n % 5 - 2) * 1.6))
	await _heavy([struck])
	check("twelve copy one blow", rule.copied_count == 12, "%d" % rule.copied_count)
	check("eight still carry a charge", horde.status.shock.find_shocked_near(player.global_position, 12.0).size() == 8)
	for n in 5:
		for index in horde.get_count():
			horde.status.shock.shock(index, 30.0, 5.0)
		await _heavy([struck])
	check("twice a second at most", rule.copied_count <= 24, "%d" % rule.copied_count)
	await _start()
	var far: Foe = _still(13.0)
	_shock(far)
	await _heavy([_still(2.0)])
	check("not beyond ten meters", _is_shocked(far))
	player.traits.remove(&"galvanic_fist")
	await frames(3)
	check("without the Fusion nobody punches", GalvanicFistRule.find(self) == null)
	player.traits.add(&"galvanic_fist")
	await frames(3)


func _test_big_ones() -> void:
	section("Heavy enemies and bosses")
	await _start()
	var brute: Foe = _still_brute(5.0)
	var near: Array[Foe] = []
	for n in 6:
		near.append(_still(6.6 + (n % 2) * 0.6, (n - 2.5) * 0.7))
	_shock(brute)
	await _heavy([_still(1.8)])
	var hurt: int = near.filter(func(foe: Foe) -> bool: return _lost(foe) > 0.0).size()
	check("a heavy one swings wide and hits four", hurt == 4, "%d" % hurt)
	await _start()
	var enemy: BigEnemy = _add_boss(player.global_position + ahead * 6.0)
	enemy.set_physics_process(false)
	var boss: Foe = Foe.from_boss(enemy)
	var fist: Foe = _still(1.8)
	for n in 5:
		_still(8.6, (n - 2) * 0.8)
	await frames(2)
	var swings: int = rule.punches.thrown_count
	for n in 4:
		_shock(boss)
		await _heavy([fist])
		await frames(32)
	check("a boss swings once in five seconds", rule.punches.thrown_count - swings == 1, "%d" % (rule.punches.thrown_count - swings))
	check("and keeps its next charge", _is_shocked(boss))
	enemy.free()


func _test_second_teacher() -> void:
	section("Second Teacher")
	await _start()
	var images: KiImages = KiImages.of(self)
	var ability: Ability = _take(&"afterimage")
	player.global_position += -ahead * 3.0
	var place: Vector3 = OPEN_GROUND + ahead * 6.0
	var foe: Foe = Foe.from_swarm(horde, spawn_tough(place + side * 1.2))
	for n in 9:
		var index: int = spawn_tough(place + _around(n, 9, 3.4))
		horde.agents.speeds[index] = 0.0
		horde.status.shock.shock(index, 30.0, 5.0)
	horde.agents.speeds[foe.get_index()] = 0.0
	ability.call("leave", place)
	check("the image teaches", images.get_images()[0].teaches == 6)
	await _wait_for(func() -> bool: return rule.copied_count > 0, 90)
	check("six copy its punch", rule.copied_count == 6, "%d" % rule.copied_count)
	var by_player: float = player.damage_log.get_amount(&"galvanic_fist")
	await _heavy([foe])
	check("those near it do not follow the player", player.damage_log.get_amount(&"galvanic_fist") == by_player)


func _test_speed_bag() -> void:
	section("Speed Bag")
	await _start()
	_take(&"lightning_ball")
	await frames(20)
	var bags: Array[Node] = _find_all("SpeedBag")
	check("one ball hangs before the player", bags.size() == 1 and _find_all("LightningBall").is_empty())
	var bag: SpeedBag = bags[0]
	var foes: Array[Foe] = [_still(3.0), _still(5.0)]
	var outside: Foe = _still(5.0, 2.5)
	for n in 3:
		for foe in foes:
			horde.status.clear(foe.get_index(), Status.Kind.SHOCKED)
		var before: float = _lost(foes[0])
		ki.note_punch(player.global_position, ahead)
		await frames(40)
		check("a punch sends it through them, both ways", _lost(foes[0]) - before > 0.0 and _is_shocked(foes[0]) and _is_shocked(foes[1]))
	check("not to the side", _lost(outside) == 0.0)
	check("it is back", bag.global_position.distance_to(player.global_position) < 2.2 and bag.knock_count == 3, "%d" % bag.knock_count)
	remove_abilities()
	await frames(2)
	check("it goes with the card", _find_all("SpeedBag").is_empty())


func _test_call_and_answer() -> void:
	section("Call and Answer")
	await _start()
	var brute: Foe = _still_brute(6.0)
	for n in 8:
		var index: int = spawn_tough(brute.get_position() + _around(n, 8, 2.6))
		horde.agents.speeds[index] = 0.0
	_take(&"lightning_strike")
	check("the storm opens", await _wait_for(func() -> bool: return not _find_all("StormCloud").is_empty(), 60))
	await frames(80)
	check("it holds its strikes", _lost(brute) == 0.0)
	var fist: Foe = _still(1.6)
	await _heavy([fist])
	check("a heavy blow lets them fall on the biggest", _lost(brute) > 0.0)
	var hurt: int = 0
	for index in horde.query_circle(brute.get_position(), 3.4):
		hurt += 1 if horde.agents.healths[index] < TOUGH else 0
	check("which swings at everyone around it", hurt >= 9, "%d" % hurt)
	var answers: StormAnswer = _find_all("StormAnswer")[0]
	for n in 5:
		await _heavy([fist])
	check("once a second at most", answers.answer_count == 1, "%d" % answers.answer_count)


func _test_kata() -> void:
	section("Thunder Kata")
	for n in 3:
		await _start()
		for m in 30:
			var index: int = spawn_tough(player.global_position + _around(m, 30, 3.0 + m % 3 * 1.4))
			horde.agents.speeds[index] = 0.0
		var ability: Ability = _use(&"thunder_kata", 0, 0, 1)
		check("twenty take part", await _wait_for(func() -> bool: return int(ability.call("get_pupil_count")) == 20, 60))
		var thrown: int = rule.punches.thrown_count
		await frames(150)
		check("four punches each", rule.punches.thrown_count - thrown == 80, "%d" % (rule.punches.thrown_count - thrown))
		check("they hit each other", player.damage_log.get_amount(&"thunder_kata") > 0.0)
		check("and keep their charge", horde.status.shock.find_shocked_near(player.global_position, 12.0).size() >= 20)


func _test_one_inch_punch() -> void:
	section("One-Inch Punch")
	var damages: Array[float] = []
	for charged in [0, 0, 3]:
		await _start(&"stormfist", 0)
		var line: Array[Foe] = []
		for n in 5:
			line.append(_still(1.8 + n * 2.0))
			if n < charged:
				_shock(line[n])
		await _press_skill()
		await frames(5)
		check("for a moment nothing happens", _lost(line[4]) == 0.0)
		var last_place: Vector3 = line[4].get_position()
		var first_place: Vector3 = line[1].get_position()
		await frames(30)
		damages.append(_lost(line[4]))
		check("the last one takes the blow", _lost(line[4]) > _lost(line[1]) * (2.0 if charged > 0 else 5.0), "%.0f and %.0f" % [_lost(line[4]), _lost(line[1])])
		check("and flies, the others hardly move", RiftSpots.flat_distance(line[4].get_position(), last_place) > 1.5 and RiftSpots.flat_distance(line[1].get_position(), first_place) < 0.6)
	check("Shocked ones count twice", damages[2] > damages[1] * 1.3, "%.0f and %.0f" % [damages[1], damages[2]])
	await _start(&"stormfist", 0)
	var enemy: BigEnemy = _add_boss(player.global_position + ahead * 3.4)
	enemy.set_physics_process(false)
	enemy.health.max_health = 400.0
	await frames(2)
	var before: float = enemy.health.get_current_health()
	await _press_skill()
	await frames(30)
	var taken: float = before - enemy.health.get_current_health()
	check("a boss loses 5% at most", taken > 0.0 and taken <= 400.0 * 0.05 * 1.3, "%.1f" % taken)
	enemy.free()


func _test_class_line() -> void:
	section("Stormfist, Thunder Sifu, The Thousand-Fisted Storm")
	for tier: int in [0, 3]:
		await _start(&"stormfist", tier)
		for n in 5:
			_still(1.8 + n * 2.0)
		var beside: Array[Foe] = []
		for n in 4:
			beside.append(_still(1.8 + n * 2.0, 1.7))
			beside.append(_still(1.8 + n * 2.0, -1.7))
		await _press_skill()
		await frames(35)
		var hurt: int = beside.filter(func(foe: Foe) -> bool: return _lost(foe) > 0.0).size()
		check("tier %d: Passed Along strikes to the sides only from Epic" % tier, (hurt >= 3) == (tier == 3), "%d" % hurt)
	await _start(&"stormfist", 5)
	for n in 30:
		_shock(_still(3.5 + floorf(n / 6.0) * 1.3, (n % 6 - 2.5) * 1.2))
	await _heavy([_still(1.6)])
	check("24 copy the blow", rule.copied_count == 24, "%d" % rule.copied_count)
	var charged: int = horde.status.shock.find_shocked_near(player.global_position, 14.0).size()
	check("and leave others Shocked", charged > 6, "%d" % charged)
