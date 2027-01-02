extends "res://tests/void_harness.gd"
## Tests the Spirit Storm Fusion (Lightning + Soul): souls that stand, the
## lightning that goes over them and its limits, the three transformations,
## Banshee, Last March and the class line.
## Run with: tests/run_all.sh spirit_storm

const OWN: Array[String] = ["ChainRun", "BansheeRun", "SoulMarch", "LightningBall", "SoulFlights"]

var rule: SpiritStormRule
var souls: StandingSouls
var marks: MarkRules


func _run_tests() -> void:
	await _test_standing()
	await _test_limits()
	await _test_chain()
	await _test_arcs()
	await _test_departed()
	await _test_held_hands()
	await _test_ghost_ball()
	await _test_banshee()
	await _test_last_march()
	await _test_class_line()


func _test_standing() -> void:
	section("Souls that stand")
	await _start()
	var foe: Foe = _still(_ahead(6.0))
	marks.mark_foe(foe)
	var held: int = player.souls.current
	_kill(foe)
	await frames(3)
	check("a Marked enemy leaves its soul standing", souls.all.size() == 1)
	check("it has not paid yet", player.souls.current == held)
	await frames(150)
	check("it stands for nearly three seconds", souls.all.size() == 1)
	await frames(40)
	check("then it flies home and pays once", souls.all.is_empty() and player.souls.current - held in [1, 2], "%d" % (player.souls.current - held))
	foe = _still(_ahead(6.0))
	_kill(foe)
	await frames(3)
	check("one without a Mark leaves none", souls.all.is_empty())


func _test_limits() -> void:
	section("Their limits")
	await _start()
	for n in 26:
		var foe: Foe = _still(_ahead(6.0) + _around(n, 26, 3.0))
		marks.mark_foe(foe)
		_kill(foe)
	await frames(3)
	check("twenty stand at most", souls.all.size() == StandingSouls.MOST, "%d" % souls.all.size())
	check("strength stops at double", is_equal_approx(SpiritStormRule.get_strength(30), 2.0))
	TrainingBuild.clear_class(player)
	player.traits.remove(&"spirit_storm")
	await frames(3)
	check("without the rule nothing stands", SpiritStormRule.find(self) == null and player.souls.soul_takers.is_empty())
	player.traits.add(&"spirit_storm")
	await frames(3)


func _test_chain() -> void:
	section("A chain goes over the dead")
	await _start()
	var near: Foe = _still(_ahead(4.0))
	for n in 3:
		souls.add(_ahead(7.5 + n * 3.5), 0.0, 1.0, null)
	var far: Foe = _still(_ahead(18.0))
	# With its first jump.
	_use(&"chain_lightning", 0, 0, 2)
	check("it crosses a gap over three souls", await _wait_for(func() -> bool: return _is_hurt(far), 120))
	remove_abilities()
	var first: float = TOUGH - horde.agents.healths[near.get_index()]
	var second: float = TOUGH - horde.agents.healths[far.get_index()]
	check("and is stronger for each", second > first * 0.85 * 1.2, "%.1f then %.1f" % [first, second])
	await _start()
	_still(_ahead(4.0))
	souls.add(_ahead(7.5), 0.0, 1.0, null)
	far = _still(_ahead(18.0))
	_use(&"chain_lightning", 0, 0, 1)
	await frames(80)
	check("souls that lead nowhere are left alone", rule.crossed_count == 0 and not _is_hurt(far))


func _test_arcs() -> void:
	section("Arcs")
	await _start()
	var from: Foe = _still(_ahead(4.0))
	souls.add(_ahead(7.0), 0.0, 1.0, null)
	souls.add(_ahead(10.0), 0.0, 1.0, null)
	var far: Foe = _still(_ahead(13.0))
	horde.status.shock.shock(from.get_index(), 5.0, 10.0)
	horde.status.shock.discharge(from.get_index())
	await frames(4)
	var taken: float = TOUGH - horde.agents.healths[far.get_index()]
	check("one arc reaches further, 20% harder", absf(taken - 12.0) < 0.6, "%.1f" % taken)
	var power: float = horde.agents.status_powers[far.get_index() * Status.COUNT + Status.Kind.SHOCKED]
	check("the charge it leaves does not grow", is_equal_approx(power, 10.0), "%.1f" % power)
	check("arcs do not eat the souls", souls.all.size() == 2)


func _test_departed() -> void:
	section("Line of the Departed")
	for time in 3:
		await _start()
		_still(_ahead(4.0))
		for n in 12:
			souls.add(_ahead(5.2 + n * 0.7), 0.0, 1.0, null)
		for n in 6:
			_still(_ahead(14.0) + _around(n, 6, 1.2))
		_use_fusion(&"chain_lightning")
		var has_flown: bool = await _wait_for(func() -> bool: return SoulFlights.of(self).count_loose() > 0, 120)
		check("the souls it passed fly out", has_flown, "%d" % SoulFlights.of(self).count_loose())
		check("ten at most, and they stand no more", SoulFlights.of(self).count_loose() <= 10 and souls.all.size() <= 5, "%d left" % souls.all.size())
		remove_abilities()
		check("each hunts somebody", await _wait_for(func() -> bool: return player.damage_log.get_amount(Souls.LOOSED) > 0.0, 200))


func _test_held_hands() -> void:
	section("Held Hands")
	await _start()
	for n in 8:
		souls.add(_ahead(4.0) + _around(n, 8, 2.0), 0.0, 1.0, null)
	_use_fusion(&"soul_drain")
	await frames(10)
	check("six threads catch souls", souls.all.filter(func(soul: StandingSoul) -> bool: return soul.is_tied).size() == 6)
	await frames(230)
	check("those on a thread are still there", souls.all.size() == 6, "%d" % souls.all.size())
	player.global_position = OPEN_GROUND + Vector3(6.0, 0.0, 0.0)
	await frames(90)
	var near: int = souls.all.filter(func(soul: StandingSoul) -> bool: return soul.place.distance_to(player.global_position) < 12.0).size()
	check("they walk after the player", near >= 5, "%d" % near)
	check("but not for ever", await _wait_for(func() -> bool: return souls.all.is_empty(), 420))


func _test_ghost_ball() -> void:
	section("Ghost Ball")
	await _start()
	for n in 8:
		souls.add(_ahead(3.5) + _around(n, 8, 1.4), 0.0, 1.0, null)
	_still(_ahead(9.0))
	# The Great Ball: a Scatter ball breaks into three when it is hit.
	_use_fusion(&"lightning_ball", 1)
	await _wait_for(func() -> bool: return not LightningBall.get_all(self).is_empty(), 60)
	remove_abilities()
	var ball: LightningBall = LightningBall.get_all(self)[0]
	check("it gathers six", await _wait_for(func() -> bool: return _count_carried() == 6, 60), "%d" % _count_carried())
	ball.speed = 16.0
	ball.push(Vector3.RIGHT)
	ball.time_left = 15.0
	check("a wall makes it set them down", await _wait_for(func() -> bool: return _count_carried() == 0 and souls.all.size() >= 6, 600), "%d carried" % _count_carried())
	var fresh: int = souls.all.filter(func(soul: StandingSoul) -> bool: return soul.left > 2.7).size()
	check("and their time starts over", fresh >= 6, "%d" % fresh)
	if is_instance_valid(ball):
		ball.free()
	await frames(2)
	check("nobody stays carried without a ball", _count_carried() == 0)


func _test_banshee() -> void:
	section("Banshee")
	for time in 3:
		await _start()
		var crowd: Array[Foe] = []
		for n in 10:
			souls.add(_ahead(3.0 + n * 2.0), 0.0, 1.0, null).is_kept = true
		for n in 6:
			crowd.append(_still(_ahead(4.0 + n * 2.0) + Vector3(1.5, 0.0, 0.0)))
		var ability: Ability = _use(&"banshee", 0, 0, 1)
		check("she comes", await _wait_for(func() -> bool: return not _find_all("BansheeRun").is_empty(), 60))
		ability.set_physics_process(false)
		var run: BansheeRun = _find_all("BansheeRun")[0]
		await _wait_for(func() -> bool: return not is_instance_valid(run) or run.stops_left == 0, 420)
		check("and visits eight souls", is_instance_valid(run) and run.scream_count == 8)
		check("all she screamed at are Shocked and Marked", crowd.all(func(foe: Foe) -> bool: return marks.is_marked(foe.get_index()) and _is_hurt(foe)))
	await _start()
	for n in 5:
		_still(_ahead(4.0 + n * 3.5))
	_use(&"banshee", 0, 0, 1)
	await _wait_for(func() -> bool: return not _find_all("BansheeRun").is_empty(), 60)
	remove_abilities()
	var alone: BansheeRun = _find_all("BansheeRun")[0]
	await _wait_for(func() -> bool: return not is_instance_valid(alone) or alone.stops_left == 0, 300)
	check("without souls she visits three enemies", is_instance_valid(alone) and alone.scream_count == 3)


func _test_last_march() -> void:
	section("Last March")
	await _start()
	TrainingBuild.set_class(player, &"stormshade", 1)
	for time in 3:
		await _clean_up()
		var ahead: Vector3 = SkillAim.get_flat_direction(player)
		var side: Vector3 = ahead.cross(Vector3.UP)
		for n in 6:
			souls.add(OPEN_GROUND + side * (n - 2.5) * 1.2, 0.0, 1.0, null)
		var row: Array[Foe] = []
		for n in 5:
			row.append(_still(_ahead(6.0) + side * (n - 2.0)))
		await _press()
		await frames(110)
		var arrived: int = souls.all.filter(func(soul: StandingSoul) -> bool: return (soul.place - OPEN_GROUND).dot(ahead) > 10.5).size()
		check("they walk 12 m", arrived == 6, "%d" % arrived)
		check("and strike who they walk through", row.all(_is_hurt))
		check("then they stand again", souls.all.size() == 6 and souls.all[0].left > 1.5)
	await _clean_up()
	await _press()
	check("with none standing three rise", souls.all.size() == 3, "%d" % souls.all.size())


func _test_class_line() -> void:
	section("The class line")
	await _start()
	TrainingBuild.set_class(player, &"stormshade", 3)
	await _clean_up()
	var side: Vector3 = SkillAim.get_flat_direction(player).cross(Vector3.UP)
	souls.add(OPEN_GROUND + side * 4.0, 0.0, 1.0, null)
	souls.add(OPEN_GROUND - side * 4.0, 0.0, 1.0, null)
	# Between the two, where nobody walks.
	var middle: Foe = _still(_ahead(12.0))
	await _press()
	check("Epic: a current runs from soul to soul", await _wait_for(func() -> bool: return _is_hurt(middle), 200))
	check("and the march ends", await _wait_for(func() -> bool: return _find_all("SoulMarch").is_empty(), 120))
	TrainingBuild.set_class(player, &"stormshade", 5)
	await _clean_up()
	for n in 5:
		souls.add(OPEN_GROUND + side * (n - 2.0) * 1.5, 0.0, 1.0, null)
	var weak: Foe = _still(_ahead(13.0) + side * 3.0)
	horde.agents.healths[weak.get_index()] = 30.0
	marks.mark_foe(weak, 20.0)
	for n in 6:
		_still(_ahead(13.0) + _around(n, 6, 2.0))
	await _press()
	var march: SoulMarch = _find_all("SoulMarch")[0]
	var most: Array[int] = [0]
	for n in 420:
		if not is_instance_valid(march):
			break
		most[0] = march.bolt_count
		await physics_frame
	check("Mythic: every soul calls a bolt, and the dead one too", most[0] >= 6 and most[0] <= 30, "%d" % most[0])
	TrainingBuild.clear_class(player)


# --- Helpers ----------------------------------------------------------------

func _start() -> void:
	TrainingBuild.unlock_fusion(player, &"spirit_storm")
	await _clean_up()
	TrainingBuild.clear_class(player)


func _clean_up() -> void:
	for kind in OWN:
		for node in _find_all(kind):
			node.free()
	remove_abilities()
	await frames(2)
	await clear_horde()
	await place(OPEN_GROUND)
	await frames(65)
	rule = SpiritStormRule.find(self)
	souls = rule.souls
	souls.all.clear()
	rule.crossed_count = 0
	marks = MarkRules.find(self)
	# Souls count only for a player with a Soul card.
	player.loadout.set_all_school_cards({Schools.School.SOUL: 1})
	player.souls.current = 0
	player.souls.set("_trickle_wait", -9.0)
	player.damage_log.get("_totals").clear()


func _use_fusion(id: StringName, form: int = 0) -> void:
	TrainingBuild.set_ability(player, id, AbilityTier.Tier.EPIC, form, 1, true).set("_cooldown_left", 0.03)


func _still(at: Vector3) -> Foe:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return Foe.from_swarm(horde, index)


func _kill(foe: Foe) -> void:
	foe.strike(_make_hit(TOUGH * 9.0, Schools.School.SOUL), Vector3.ZERO)


func _is_hurt(foe: Foe) -> bool:
	return foe.get_health_share() < 1.0


func _count_carried() -> int:
	return souls.all.filter(func(soul: StandingSoul) -> bool: return soul.is_carried).size()


func _ahead(distance: float) -> Vector3:
	return OPEN_GROUND + SkillAim.get_flat_direction(player) * distance


func _press() -> void:
	await frames(3)
	var skill: ManualSkill = player.skills.get_skill(PRIMARY)
	skill.make_ready()
	skill.press()
	await frames(1)
