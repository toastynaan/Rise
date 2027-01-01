extends "res://tests/heavy_blow_harness.gd"
## Tests the Empty Sword Fusion (Blade + Ki): the cut and its length, the
## three transformations, The Other Duelist, One Stroke and the class line.
## Run with: tests/run_all.sh empty_sword

const FUSION: StringName = &"empty_sword"


func _run_tests() -> void:
	await _test_rule()
	await _test_bladed_hands()
	await _test_waiting_swordsman()
	await _test_turned_wrist()
	await _test_other_duelist()
	await _test_one_stroke()
	await _test_class_line()


func _test_rule() -> void:
	section("The cut of an empty hand")
	await _start(FUSION)
	var rule: EmptySwordRule = EmptySwordRule.find(self)
	var way: Vector3 = _ahead()
	var near: int = _still(OPEN_GROUND + way * 2.5)
	var far: int = _still(OPEN_GROUND + way * 9.0)
	check("without a run it is 3 m long", rule.get_length() == 3.0)
	_strike([near], way)
	await frames(30)
	check("it cuts who is near and not who is far", _lost(near) > 10.0 and _lost(far) == 0.0)
	var before: float = _lost(near)
	_strike([near], way)
	await frames(20)
	check("one a second at most", _lost(near) - before < 3.0 and rule.cut_count == 1)
	for n in 3:
		await place(OPEN_GROUND)
		rule._run = 12.0
		rule._wait = 0.0
		before = _lost(far)
		_strike([near], way)
		await frames(30)
		check("after a run of 12 m it reaches the far one", _lost(far) > before and rule.cut_count == n + 2)
	await _start(FUSION)
	rule = EmptySwordRule.find(self)
	Input.action_press("move_forward")
	await frames(60)
	release_all()
	check("running makes it longer", rule.get_length() > 5.0, "%.1f m" % rule.get_length())


func _test_bladed_hands() -> void:
	section("Bladed Hands")
	await _start(FUSION)
	var way: Vector3 = _ahead()
	var felled: int = _still(OPEN_GROUND + way * 1.2)
	var standing: int = _still(OPEN_GROUND + way * 2.0)
	horde.bodies.fell(felled)
	var flurry: Ability = _set_card(&"flurry")
	flurry._cooldown_left = 0.0
	await _wait_for(func() -> bool: return _lost(standing) > 0.0, 60)
	check("the first punch passes over the Felled", _lost(standing) > 0.0 and _lost(felled) == 0.0)
	var serial: int = horde.agents.serials[felled]
	check("the heavy blow finishes them", await _wait_for(func() -> bool: return horde.agents.find(serial) == -1, 200))


func _test_waiting_swordsman() -> void:
	section("Waiting Swordsman")
	var card: Ability
	for n in 3:
		await _start(FUSION)
		card = _set_card(&"afterimage")
		var there: Vector3 = OPEN_GROUND + _ahead() * 7.0
		for m in 3:
			_still(there + _around(m, 6, 1.8))
		card.leave(there)
		await frames(40)
		check("it waits for a fourth", _lost(0) == 0.0 and KiImages.of(self).get_images().size() == 1)
		_still(there + _around(4, 6, 1.8))
		await frames(12)
		var cut: int = 0
		for index in 4:
			cut += 1 if _lost(index) > 0.0 else 0
		check("then cuts all four and is gone", cut == 4 and KiImages.of(self).get_images().is_empty(), "%d" % cut)


func _test_turned_wrist() -> void:
	section("Turned Wrist")
	for pair: bool in [true, false]:
		await _start(FUSION)
		var card: Ability = _set_card(&"phantom_blades")
		var side: Vector3 = _ahead().cross(Vector3.UP)
		for n in 3:
			_still(OPEN_GROUND + _ahead() * (3.0 + n * 5.0) + side * 1.0)
			if pair:
				_still(OPEN_GROUND + _ahead() * (3.0 + n * 5.0) + side * 2.6)
		Input.action_press("move_forward")
		await _wait_for(func() -> bool: return card._wrist.turn_count + card._wrist.arm_count >= 2, 240)
		release_all()
		await frames(15)
		if pair:
			check("those passed strike their neighbors", card._wrist.turn_count >= 2 and _lost(1) > 0.0 and _lost(0) == 0.0, "%d" % card._wrist.turn_count)
		else:
			check("alone they lose the arm", card._wrist.arm_count >= 2 and horde.bodies.has(0, HordeBodies.Flag.MAIMED))


func _test_other_duelist() -> void:
	section("The Other Duelist")
	for n in 3:
		await _start(FUSION)
		var way: Vector3 = _ahead()
		var row: Array[int] = []
		for m in 5:
			row.append(_still(OPEN_GROUND + way * (6.5 + m * 0.7) + way.cross(Vector3.UP) * (0.95 if m % 2 == 0 else -0.95)))
		give(&"other_duelist")
		player.loadout.get_abilities()[0]._cooldown_left = 0.0
		var stands: bool = await _wait_for(func() -> bool: return not _find_all("DuelShadow").is_empty(), 60)
		player.loadout.get_abilities()[0]._cooldown_left = 100.0
		var shadow: DuelShadow = _find_all("DuelShadow")[0]
		await frames(40)
		check("a shadow waits behind the group", stands and shadow.is_waiting() and shadow.global_position.distance_to(player.global_position) > 7.0)
		Input.action_press("move_forward")
		await _wait_for(func() -> bool: return not is_instance_valid(shadow) or shadow.has_cut, 240)
		release_all()
		var cut: int = row.filter(func(index: int) -> bool: return _lost(index) > 0.0).size()
		check("running at it cuts all in between", cut == 5, "%d" % cut)


func _test_one_stroke() -> void:
	section("One Stroke")
	await _start(FUSION)
	player.skills.equip(PRIMARY, player.ability_pool.find(&"one_stroke"))
	var skill: ManualSkill = player.skills.get_skill(PRIMARY)
	var way: Vector3 = _ahead()
	var near: int = _still(OPEN_GROUND + way * 3.5)
	var far: int = _still(OPEN_GROUND + way * 7.0)
	for n in 2:
		var before: float = _lost(near)
		_press()
		await frames(20)
		check("the player stands and is safe", skill.is_standing() and health.is_safe() and _lost(near) == before)
		await frames(55)
		check("nobody strikes: half as long, where the camera looks", _lost(near) > before and _lost(far) == 0.0 and not skill.is_standing())
	await _start(FUSION)
	player.skills.equip(PRIMARY, player.ability_pool.find(&"one_stroke"))
	skill = player.skills.get_skill(PRIMARY)
	_open_player()
	var boss: BigEnemy = _add_boss(OPEN_GROUND - way * 8.0)
	await frames(3)
	boss.set_physics_process(false)
	far = _still(OPEN_GROUND - way * 7.5 + way.cross(Vector3.UP) * 2.0)
	_press()
	await frames(5)
	var full: float = health.get_ratio()
	horde.strikes.note_miss(Foe.from_boss(boss))
	await frames(3)
	check("a strike sets it off on that side", _lost(far) > 0.0 and skill.last_way.dot(way) < 0.0 and skill.last_length >= 9.0)
	check("a boss takes the blow and lives", boss.health.get_ratio() < 1.0 and boss.is_alive() and health.get_ratio() == full)
	boss.free()
	for n in 3:
		await _start(FUSION)
		player.skills.equip(PRIMARY, player.ability_pool.find(&"one_stroke"))
		skill = player.skills.get_skill(PRIMARY)
		_open_player()
		for m in 16:
			spawn_tough(OPEN_GROUND + _around(m, 16, 1.4))
		await frames(40)
		_press()
		check("the swarm's own strike sets it off", await _wait_for(func() -> bool: return not skill.is_standing(), 58))
		check("nothing asks the swarm to strike after it", not horde.strikes._asked.has(&"one_stroke"))


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _start(FUSION, &"swordless_adept", tier)
		var rule: EmptySwordRule = EmptySwordRule.find(self)
		var way: Vector3 = _ahead()
		var near: int = _still(OPEN_GROUND + way * 2.5)
		rule._run = 16.0
		for n in 20:
			rule._path.append(OPEN_GROUND - way * (16.0 - n * 0.8))
		var behind: int = _still(OPEN_GROUND - way * 8.0)
		_strike([near], way)
		await frames(90)
		check("tier %d: the cut comes back: %s" % [tier, tier >= 3], (rule.back_count == 1) == (tier >= 3), "%d" % rule.back_count)
		check("tier %d: and follows the path: %s" % [tier, tier == 5], (_lost(behind) > 0.0) == (tier == 5))
	check("it ends as The Hand That Cuts", player.classes.get_display_name() == "The Hand That Cuts")
	check("it carries One Stroke", player.skills.get_skill(PRIMARY).definition.id == &"one_stroke")
