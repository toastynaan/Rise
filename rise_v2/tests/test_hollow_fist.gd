extends "res://tests/heavy_blow_harness.gd"
## Tests the Hollow Fist Fusion (Necromancy + Ki): the hollow skeletons, the
## three transformations, Stiff Procession, Out of Their Skins and the class
## line. Run with: tests/run_all.sh hollow_fist

const FUSION: StringName = &"hollow_fist"

var rule: HollowFistRule


func _begin(class_id: StringName = &"", tier: int = 0) -> void:
	await _start(FUSION, class_id, tier)
	rule = HollowFistRule.find(self)


func _run_tests() -> void:
	await _test_rule()
	await _test_wake_the_floor()
	await _test_bones_at_the_corner()
	await _test_sparring_giant()
	await _test_stiff_procession()
	await _test_out_of_their_skins()
	await _test_class_line()


## Kills a row of `count` with one heavy blow.
func _kill(count: int, distance: float = 3.0) -> void:
	var indexes: Array[int] = []
	for n in count:
		indexes.append(spawn_tough(OPEN_GROUND + _ahead() * distance + _ahead().cross(Vector3.UP) * (n - count * 0.5)))
	await frames(1)
	# From the last one down, so that no index moves.
	indexes.reverse()
	_strike(indexes, _ahead(), TOUGH * 10.0)
	await frames(3)


func _test_rule() -> void:
	section("Knocked out of its skeleton")
	await _begin()
	await _kill(5)
	check("one blow leaves three at most", rule.get_hollow().size() == 3, "%d" % rule.get_hollow().size())
	check("they stand at once and look away from the player", rule.get_hollow().all(func(summon: Summon) -> bool: return summon.is_up() and summon.is_passing()))
	for n in 4:
		await _kill(3)
	check("ten at once", rule.get_hollow().size() == 10, "%d" % rule.get_hollow().size())
	await frames(380)
	check("after six seconds they are gone", rule.get_hollow().is_empty() and army.get_count() == 0, "%d" % army.get_count())
	var brute: int = _spawn_brute(OPEN_GROUND + _ahead() * 3.0)
	_strike([brute], _ahead(), TOUGH * 20.0)
	await frames(3)
	check("a heavy enemy leaves a big one", rule.get_hollow().size() == 1 and rule.get_hollow()[0].size > 1.4 and rule.get_hollow()[0].type.grip == 3)
	var plain: int = spawn_tough(OPEN_GROUND + _ahead() * 4.0)
	horde.damage_agent(plain, _make_hit(TOUGH * 10.0), _ahead())
	await frames(3)
	check("another death leaves none", rule.get_hollow().size() == 1)


func _test_wake_the_floor() -> void:
	section("Wake the Floor")
	for n in 3:
		await _begin()
		var card: Ability = _set_card(&"ki_wave")
		for m in 8:
			army.graves.add(OPEN_GROUND + _ahead() * (2.0 + (m / 2) * 1.5) + _ahead().cross(Vector3.UP) * (m % 2 * 2.0 - 1.0))
		for m in 6:
			spawn_tough(OPEN_GROUND + _ahead() * 6.0 + _around(m, 6, 1.0))
		var open: int = army.graves.count()
		card._activate()
		await frames(50)
		check("six rise behind the wave", army.get_count() == 6, "%d" % army.get_count())
		check("the graves stay open", army.graves.count() == open)
		await frames(50)
		check("they strike", player.damage_log.get_amount(&"wake_the_floor") > 0.0)
		await frames(120)
		check("and crumble after three seconds", army.get_count() == 0, "%d" % army.get_count())


func _test_bones_at_the_corner() -> void:
	section("Bones at the Corner")
	for n in 3:
		await _begin()
		var card: Ability = _set_card(&"afterimage")
		var there: Vector3 = OPEN_GROUND + _ahead() * 6.0
		for m in 6:
			spawn_tough(there + _ahead() * 3.0 + _around(m, 6, 1.0))
		card.leave(there)
		check("a skeleton stands there", army.get_count() == 1 and not KiImages.of(self).get_images()[0].body.visible)
		var held: Array[int] = [0]
		await _wait_for(func() -> bool:
			held[0] = maxi(held[0], army.summons[0].grips.size() if army.get_count() > 0 else 0)
			return army.get_count() == 0, 200)
		check("and held two", held[0] == 2, "%d" % held[0])


func _test_sparring_giant() -> void:
	section("Sparring Giant")
	await _begin()
	var card: Ability = _set_card(&"bone_colossus")
	army.add_free_raises(ArmySim.Unit.COLOSSUS, 1)
	card._cooldown_left = 0.0
	await _wait_for(func() -> bool: return army.count_of(ArmySim.Unit.COLOSSUS) > 0 and army.summons[0].is_up(), 200)
	var giant: Summon = army.summons[0]
	for n in 3:
		await clear_horde()
		await frames(125)
		giant.attack_wait = 5.0
		var way: Vector3 = RiftSpots.flat(giant.position - player.global_position).normalized()
		var before: int = card._sparring.swatted_count
		for m in 9:
			var index: int = spawn_tough(giant.position - way * 2.2 + way.cross(Vector3.UP) * (m - 4) * 0.3)
			horde.bodies.force.throw(index, way * 10.0 + Vector3.UP * 3.0, 0.0, &"test")
		await _wait_for(func() -> bool: return card._sparring.swatted_count > before, 40)
		var swatted: int = card._sparring.swatted_count - before
		await frames(40)
		var near: int = 0
		for index in horde.get_count():
			near += 1 if KiFloor.is_down(horde, index) and horde.agents.positions[index].distance_to(player.global_position) < 3.6 else 0
		check("those knocked into it lie at the player's feet", swatted >= 3 and swatted <= 6 and near >= swatted - 1, "%d swatted, %d there" % [swatted, near])


func _test_stiff_procession() -> void:
	section("Stiff Procession")
	for n in 3:
		await _begin()
		var goal: Vector3 = OPEN_GROUND + _ahead() * 9.0
		for m in 8:
			_still(goal + _around(m, 8, 1.4))
		rule.last_place = goal
		give(&"stiff_procession")
		player.loadout.get_abilities()[0]._cooldown_left = 0.0
		await _wait_for(func() -> bool: return not _find_all("StiffDead").is_empty(), 60)
		player.loadout.get_abilities()[0]._cooldown_left = 100.0
		var dead: StiffDead = _find_all("StiffDead")[0]
		check("four rise", dead.walkers.size() == 4 and army.get_count() == 4)
		await _wait_for(func() -> bool: return dead.landing_count >= 4, 330)
		check("they hop to the last heavy blow", dead.walkers[0].position.distance_to(goal) < 2.5, "%.1f m" % dead.walkers[0].position.distance_to(goal))
		check("and hurt who stands there", _lost(0) > 0.0)
		check("after six seconds they are gone", await _wait_for(func() -> bool: return army.get_count() == 0, 300))


func _test_out_of_their_skins() -> void:
	section("Out of Their Skins")
	for n in 3:
		await _begin()
		player.skills.equip(PRIMARY, player.ability_pool.find(&"out_of_their_skins"))
		for m in 16:
			var weak: int = spawn_tough(OPEN_GROUND + _ahead() * (2.5 + m / 4 * 0.8) + _ahead().cross(Vector3.UP) * (m % 4 - 1.5) * 0.7)
			horde.agents.healths[weak] = TOUGH * 0.4
		var fresh: int = spawn_tough(OPEN_GROUND + _ahead() * 1.8)
		var brute: int = _spawn_brute(OPEN_GROUND + _ahead() * 5.5 + _ahead().cross(Vector3.UP))
		var serial: int = horde.agents.serials[brute]
		var other: int = horde.agents.serials[fresh]
		await frames(2)
		_press()
		await frames(4)
		check("twelve leave their skeletons, past the ten", rule.get_hollow().size() == 12, "%d" % rule.get_hollow().size())
		check("the others lie down", KiFloor.is_down(horde, horde.agents.find(other)))
		check("the heavy one is hit and Ruptured", _lost(horde.agents.find(serial)) > 0.0 and horde.status.ruptures.is_ruptured(horde.agents.find(serial)))


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _begin(&"hollow_monk", tier)
		await _kill(3)
		var target: int = _still(OPEN_GROUND - _ahead() * 2.0)
		_strike([target], -_ahead())
		await frames(4)
		check("tier %d: they strike in step: %s" % [tier, tier >= 3], (rule.drill_count == 1) == (tier >= 3), "%d" % rule.drill_count)
		await frames(20)
		var victim: Summon = rule.get_hollow()[0]
		var weak: int = spawn_tough(victim.position + Vector3(0.6, 0.0, 0.0))
		horde.agents.healths[weak] = 1.0
		horde.bodies.hold(weak, 60.0)
		victim.life_left = 0.1
		victim.attack_wait = 5.0
		var raised: int = rule.raised_count
		await frames(15)
		check("tier %d: a last blow, and it leaves one more: %s" % [tier, tier == 5], (rule.last_blow_count >= 1) == (tier == 5) and (rule.raised_count > raised) == (tier == 5), "%d" % rule.last_blow_count)
	for summon in rule.get_hollow():
		summon.life_left = minf(summon.life_left, 0.2)
	await frames(30)
	var blows: int = rule.last_blow_count
	for summon in rule.get_hollow():
		summon.life_left = 0.1
	await frames(15)
	check("those it leaves pass nothing on", rule.last_blow_count == blows, "%d, then %d" % [blows, rule.last_blow_count])
	check("it ends as Grandmaster of the Dead", player.classes.get_display_name() == "Grandmaster of the Dead")
	check("it carries Out of Their Skins", player.skills.get_skill(PRIMARY).definition.id == &"out_of_their_skins")
