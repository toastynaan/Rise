extends "res://tests/ki_fist_harness.gd"
## Tests the Vanishing Blow Fusion (Void + Ki): outlines, what happens in
## them and their limits, the fists that land twice, the three
## transformations, Room of Fists, Shattered Air and the class line.
## Run with: tests/run_all.sh vanishing_blow

var rule: VanishingBlowRule


func _run_tests() -> void:
	await _test_outline()
	await _test_pressed()
	await _test_limits()
	await _test_late_fists()
	await _test_arms_length()
	await _test_nobody_behind()
	await _test_open_corner()
	await _test_room_of_fists()
	await _test_shattered_air()
	await _test_class_line()


func _start(class_id: StringName = &"", tier: int = 0) -> void:
	await _begin(&"vanishing_blow", class_id, tier)
	rule = VanishingBlowRule.find(self)
	rule.outlines.all.clear()
	rule.outlines.pressed_count = 0
	rule.fists.landed_count = 0
	await clear_horde()


func _test_outline() -> void:
	section("Out of the world and back")
	for n in 3:
		await _start()
		var foe: Foe = _still(3.0)
		horde.status.ruptures.rupture(foe.get_index(), 30.0, 5.0)
		await _heavy([foe])
		check("it is gone", not foe.is_alive() and horde.get_count() == 0 and rule.outlines.all.size() == 1)
		var place: Vector3 = rule.outlines.all[0].place
		await frames(100)
		check("still gone after a second and a half", horde.get_count() == 0)
		check("then it is back in its outline", await _wait_for(func() -> bool: return horde.get_count() == 1, 40) and RiftSpots.flat_distance(horde.agents.positions[0], place) < 0.6)
		check("alive, on the floor, with its state", KiFloor.is_down(horde, 0) and horde.status.ruptures.is_ruptured(0) and horde.agents.healths[0] < TOUGH)
		await _heavy([Foe.from_swarm(horde, 0)])
		check("and not knocked out again at once", rule.outlines.all.is_empty() and horde.get_count() == 1)


func _test_pressed() -> void:
	section("Two in one place")
	for n in 3:
		await _start()
		var foe: Foe = _still(3.0)
		await _heavy([foe])
		var other: Foe = Foe.from_swarm(horde, spawn_tough(rule.outlines.all[0].place))
		horde.agents.speeds[other.get_index()] = 0.0
		horde.status.ruptures.rupture(other.get_index(), 30.0, 5.0)
		var witness: Foe = _still(4.6)
		check("both die", await _wait_for(func() -> bool: return rule.outlines.pressed_count == 1, 140))
		await frames(4)
		check("nobody else does", horde.get_count() == 1, "%d left" % horde.get_count())
		check("the Ruptured one bursts", _lost(witness) > 0.0)
	await _start()
	var foe: Foe = _still(3.0)
	await _heavy([foe])
	var brute: Foe = Foe.from_swarm(horde, _spawn_brute(rule.outlines.all[0].place))
	horde.agents.speeds[brute.get_index()] = 0.0
	await _wait_for(func() -> bool: return rule.outlines.pressed_count == 1, 140)
	check("a heavy one is hurt, not killed", brute.is_alive() and _lost(brute) > 0.0 and horde.get_count() == 2)


func _test_limits() -> void:
	section("Limits")
	await _start()
	var foes: Array[Foe] = []
	for n in 20:
		foes.append(_still(3.0 + floorf(n / 5.0) * 1.5, (n % 5 - 2) * 1.6))
	await _heavy(foes)
	check("twelve outlines at most", rule.outlines.all.size() == 12 and horde.get_count() == 8, "%d" % rule.outlines.all.size())
	player.traits.remove(&"vanishing_blow")
	await frames(3)
	check("all are back when the rule ends", horde.get_count() == 20, "%d" % horde.get_count())
	check("on open floor", _is_everybody_safe())
	player.traits.add(&"vanishing_blow")
	await frames(3)


func _test_late_fists() -> void:
	section("The fist stays")
	for n in 3:
		await _start()
		var brute: Foe = _still_brute(3.0)
		var mover: Foe = _still_brute(3.0, 3.0)
		await _heavy([brute, mover])
		check("a heavy one stays in the world", horde.get_count() == 2 and rule.fists.get_count() == 2)
		await frames(20)
		var first: float = _lost(brute)
		horde.agents.positions[mover.get_index()] += side * 4.0
		var moved: float = _lost(mover)
		await frames(120)
		check("the same blow lands again", _lost(brute) > first * 1.9 and _lost(brute) < first * 2.2, "%.1f then %.1f" % [first, _lost(brute)])
		check("not on one that moved away", _lost(mover) == moved)
	await _start()
	var enemy: BigEnemy = _add_boss(player.global_position + ahead * 4.0)
	enemy.set_physics_process(false)
	await frames(2)
	var boss: Foe = Foe.from_boss(enemy)
	await _heavy([boss])
	var before: float = _lost(boss)
	await frames(130)
	check("on a boss too", _lost(boss) > before and rule.fists.landed_count == 1)
	enemy.free()


func _test_arms_length() -> void:
	section("Arm's Length")
	for n in 3:
		await _start()
		var weak: Foe = _still(2.0)
		var brute: Foe = _still_brute(13.0)
		_take(&"palm_strike")
		check("the palm finds the toughest far away", await _wait_for(func() -> bool: return _lost(brute) > 0.0, 60))
		check("it is struck as hard as one beside the player", _lost(brute) >= _lost(weak))


func _test_nobody_behind() -> void:
	section("Nobody Behind")
	await _start()
	for n in 14:
		_still(-2.2 + (n % 2) * 0.7, (n - 6.5) * 0.28)
	_take(&"null_field")
	await _wait_for(func() -> bool: return player.damage_log.get_amount(&"null_field") > 0.0, 60)
	await frames(1)
	var before: int = 0
	for index in horde.get_count():
		before += 1 if (horde.agents.positions[index] - player.global_position).dot(ahead) > 0.5 else 0
	check("ten stand before the fists now", before == 10, "%d" % before)
	remove_abilities()


func _test_open_corner() -> void:
	section("Open Corner")
	await _start()
	var ability: Ability = _take(&"afterimage")
	ability.call("leave", player.global_position + ahead * 6.0 + side * 4.0)
	var door: Vector3 = player.global_position + ahead * 6.0 - side * 4.0
	ability.call("leave", door)
	for n in 8:
		var index: int = spawn_tough(door + _around(n, 8, 0.5))
		horde.agents.speeds[index] = 0.0
	await frames(4)
	check("five fall through", rule.corners.fallen_count == 5, "%d" % rule.corners.fallen_count)
	check("and stand at the image before", _count_at(player.global_position + ahead * 6.0 + side * 4.0, 3.2) == 5)
	ability.call("leave", player.global_position - ahead * 5.0)
	rule.corners.fallen_count = 0


func _test_room_of_fists() -> void:
	section("Room of Fists")
	for n in 3:
		await _start()
		for m in 14:
			_still(7.0 + _around(m, 14, 1.8).x, _around(m, 14, 1.8).z)
		var brute: Foe = _still_brute(7.0)
		_use(&"room_of_fists", 0, 0, 1)
		await _wait_for(func() -> bool: return not _find_all("FistClock").is_empty(), 60)
		remove_abilities()
		check("twelve fists strike and are done", await _wait_for(func() -> bool: return _find_all("FistClock").is_empty(), 130))
		await frames(3)
		check("the twelfth is a heavy blow", rule.outlines.all.size() >= 5 and rule.fists.get_count() == 1, "%d out" % rule.outlines.all.size())
		check("the middle one took many", _lost(brute) > 80.0, "%.0f" % _lost(brute))


func _test_shattered_air() -> void:
	section("Shattered Air")
	for n in 3:
		await _start(&"voidfist", 0)
		for m in 40:
			_still(2.0 + floorf(m / 5.0), (m % 5 - 2) * 0.55)
		var brute: Foe = _still_brute(5.0, 1.5)
		var behind: Foe = _still(-3.0)
		await _press_skill()
		await frames(3)
		check("thirty are gone", rule.outlines.all.size() == 30 and horde.get_count() == 12, "%d" % rule.outlines.all.size())
		check("a heavy one takes the blow and its fist", _lost(brute) > 0.0 and rule.fists.get_count() == 1)
		check("nobody behind is touched", behind.is_alive() and _lost(behind) == 0.0)
		await frames(140)
		check("all are back or pressed", rule.outlines.all.is_empty() and horde.get_count() <= 42 and horde.get_count() >= 42 - rule.outlines.pressed_count * 2, "%d alive, %d pressed" % [horde.get_count(), rule.outlines.pressed_count])
		check("on open floor", _is_everybody_safe())


func _test_class_line() -> void:
	section("Voidfist, Master of the Empty Palm, The Blow from Nowhere")
	for tier: int in [0, 3]:
		await _start(&"voidfist", tier)
		await _heavy([_still(3.0)])
		var near: Foe = _still(4.4)
		await frames(40)
		check("tier %d: an outline punches only from Epic" % tier, (_lost(near) > 0.0) == (tier == 3))
		var taken: float = _lost(near)
		await frames(40)
		check("once", _lost(near) == taken)
	for tier: int in [3, 5]:
		await _start(&"voidfist", tier)
		var brute: Foe = _still_brute(6.0)
		await _press_skill()
		await frames(150)
		var back: float = player.damage_log.get_amount(&"blow_from_nowhere")
		check("tier %d: the punch comes back only from Mythic" % tier, (back > 0.0) == (tier == 5), "%.0f" % back)
		check("the brute is still there", brute.is_alive())
