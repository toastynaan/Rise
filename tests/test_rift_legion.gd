extends "res://tests/void_harness.gd"
## Tests the Rift Legion Fusion (Void + Necromancy): summons that travel
## between graves, the three transformations, The Long March, Down Together
## and the class line.
## Run with: tests/run_all.sh rift_legion

const SPOT: Vector3 = Vector3(0.0, 0.0, -3.0)
const WARRIOR: ArmySim.Unit = ArmySim.Unit.WARRIOR
const _MINE: Array[String] = ["DeadFile", "LegionFall", "BuriedFists"]

var rule: RiftLegionRule:
	get:
		return RiftLegionRule.find(player)


func _run_tests() -> void:
	player.souls.trickle_interval = 0.0
	await _test_roads()
	await _test_grapplers()
	await _test_buried_fist()
	await _test_arrows()
	await _test_return_fare()
	await _test_long_march()
	await _test_skill()
	await _test_class_line()


func _test_roads() -> void:
	section("Graves lead to each other")
	await _start()
	var crowd: Vector3 = OPEN_GROUND + Vector3(0.0, 0.0, -13.0)
	_dig(OPEN_GROUND + Vector3(1.0, 0.0, 1.0))
	_dig(crowd)
	for n in 12:
		_spawn_still(crowd + _around(n, 12, 1.4 + 0.5 * (n % 3)))
	var summon: Summon = army.raise_passing(OPEN_GROUND + Vector3(1.5, 0.0, 0.0), 60.0, &"raise_warrior")
	check("one with nobody to fight climbs out beside the crowd", await _wait_for(func() -> bool: return summon.is_up() and summon.position.distance_to(crowd) < 4.0, 300))
	check("both graves stay open", army.graves.count() == 2)
	await frames(3)
	check("whoever stands there is knocked over", _count_down() > 0, "%d" % _count_down())
	var trips: int = rule.roads.travel_count
	check("it travelled once", trips == 1)
	await clear_horde()
	_dig(OPEN_GROUND)
	for n in 8:
		_spawn_still(OPEN_GROUND + Vector3(9.0, 0.0, 0.0) + _around(n, 8, 1.4))
	_dig(OPEN_GROUND + Vector3(9.0, 0.0, 0.0))
	var ticks: Array[int] = [0]
	await _wait_for(func() -> bool:
		ticks[0] += 1
		return rule.roads.travel_count > trips, 700)
	check("not again within three seconds", rule.roads.travel_count == trips or ticks[0] > 40, "%d ticks" % ticks[0])
	check("everybody is safe", _is_army_safe() and _is_everybody_safe())


func _test_grapplers() -> void:
	section("A warrior takes along whom it holds")
	for again in 3:
		await _start()
		_dig(SPOT)
		var far: Grave = _dig(OPEN_GROUND + Vector3(0.0, 0.0, -15.0))
		var summon: Summon = army.raise_passing(SPOT + Vector3(0.8, 0.0, 0.0), 60.0, &"raise_warrior")
		await frames(46)
		for n in 6:
			horde.spawn(0, summon.position + _around(n, 6, 1.0))
			horde.agents.healths[horde.get_count() - 1] = TOUGH
			horde.agents.max_healths[horde.get_count() - 1] = TOUGH
		await _wait_for(func() -> bool: return rule.roads.catch_count > 0, 200)
		check("%d: it falls in with an enemy" % (again + 1), rule.roads.catch_count > 0, "%d" % rule.roads.catch_count)
		var arrived: Array[int] = [0]
		await _wait_for(func() -> bool:
			arrived[0] = maxi(arrived[0], _count_at(far.position, 3.0))
			return arrived[0] > 0 and summon.is_up() and summon.position.distance_to(far.position) < 4.0, 150)
		check("both come up at the far grave", arrived[0] > 0 and summon.position.distance_to(far.position) < 5.0)
		check("nobody is lost or stuck", horde.get_count() == 6 and _is_everybody_safe() and _is_army_safe())
	await _start()
	_dig(SPOT)
	_dig(OPEN_GROUND + Vector3(0.0, 0.0, -15.0))
	army.raise_passing(SPOT + Vector3(0.8, 0.0, 0.0), 60.0, &"raise_warrior")
	await frames(46)
	for n in 2:
		horde.agents.speeds[_spawn_brute(SPOT + Vector3(0.8, 0.0, 1.2 - 2.4 * n))] = 0.0
	await frames(120)
	check("a heavy enemy is never taken", rule.roads.catch_count == 0)
	player.traits.remove(&"rift_legion")
	await frames(3)
	check("without the Fusion the roads are shut", rule == null and not army.orders.any(func(order: ArmyOrder) -> bool: return order is GraveRoads))


func _test_buried_fist() -> void:
	section("Buried Fist")
	await _start()
	_take(&"bone_colossus", 3, 0, 1)
	player.souls.add(50)
	var spots: Array[Vector3] = []
	for n in 3:
		spots.append(OPEN_GROUND + Vector3(-7.0 + 7.0 * n, 0.0, -11.0))
		_dig(spots[n])
	for n in 18:
		_spawn_still(spots[n % 3] + _around(n, 18, 0.9))
	for n in 10:
		_spawn_still(OPEN_GROUND + _around(n, 10, 3.0))
	await _wait_for(func() -> bool: return _fists() != null and _fists().fist_count >= 6, 1200)
	check("two slams send up six fists", _fists() != null and _fists().fist_count >= 6, "%d" % (_fists().fist_count if _fists() != null else 0))
	var hurt: int = 0
	for index in horde.get_count():
		hurt += int(_loss(index) > 0.0)
	check("enemies at the graves are hurt", hurt >= 10, "%d" % hurt)
	await frames(80)
	check("everybody is safe", _is_everybody_safe())


func _test_arrows() -> void:
	section("Arrows from Below")
	await _start()
	_take(&"raise_archer", 3, 0, 1)
	player.souls.add(50)
	var crowd: Vector3 = OPEN_GROUND + Vector3(0.0, 0.0, -20.0)
	# Dug first, a grave would be used up by the archers climbing out.
	await _wait_for(func() -> bool: return army.count_of(ArmySim.Unit.ARCHER) >= 1, 600)
	await frames(60)
	_dig(OPEN_GROUND + Vector3(3.0, 0.0, 2.0))
	var exit: Grave = _dig(crowd)
	for n in 8:
		_spawn_still(crowd + _around(n, 8, 2.0))
	await _wait_for(func() -> bool: return _sum_losses() > 0.0, 900)
	var archer: ArrowsFromBelow = player.loadout.get_abilities()[0].get("_below")
	await _wait_for(func() -> bool: return archer.risen_count >= 1, 600)
	check("arrows come up out of the far grave", archer.risen_count >= 1, "%d" % archer.risen_count)
	check("and hurt those around it", exit != null and _sum_losses() > 0.0, "%.0f damage" % _sum_losses())


func _test_return_fare() -> void:
	section("Return Fare")
	await _start()
	for n in 30:
		_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -17.0) + _around(n, 30, 1.0 + n % 3))
	var ability: Ability = _take(&"rift_portal", 3, 0, 0)
	for again in 3:
		check("portal %d opens" % (again + 1), await _wait_for(func() -> bool: return not Portals.of(player).all.is_empty(), 900))
		ability.set("_cooldown_left", 30.0)
		var portal: Portal = Portals.of(player).all[0]
		var before: int = _count_fares()
		for n in 24:
			horde.agents.speeds[spawn_tough(portal.near + Vector3(0.1 * (n % 6) - 0.25, 0.0, 0.1 * (n / 6) - 0.2))] = 0.0
		await _wait_for(func() -> bool: return portal.passed >= 20 or portal.is_closed, 500)
		await frames(3)
		var back: int = _count_fares() - before
		check("one of the dead for every five, four at most", portal.passed >= 5 and back == mini(portal.passed / 5, 4), "%d for %d" % [back, portal.passed])
		check("they stand on open floor", _is_army_safe())
		Portals.of(player).close_all()
		for summon in army.summons.duplicate():
			army.dismiss(summon)
		await clear_horde()
		for n in 30:
			_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -17.0) + _around(n, 30, 1.0 + n % 3))
		await frames(125)
		ability.set("_cooldown_left", 0.03)


func _test_long_march() -> void:
	section("The Long March")
	await _start()
	var ability: Ability = _take(&"the_long_march", 0, 0, 1)
	for again in 3:
		for n in 60:
			_spawn_still(SPOT + _around(n, 60, 0.6 + 0.8 * (n % 5)))
		var brute: int = _spawn_brute(SPOT + Vector3(0.4, 0.0, 0.0))
		horde.agents.speeds[brute] = 0.0
		var before: int = horde.get_count()
		check("march %d comes" % (again + 1), await _wait_for(func() -> bool: return not _find_all("DeadFile").is_empty(), 900))
		ability.set("_cooldown_left", 30.0)
		var file: DeadFile = _find_all("DeadFile")[0] as DeadFile
		check("eight dead", army.get_count() == 8, "%d" % army.get_count())
		check("from wall to wall", file.from.distance_to(file.to) >= 7.0 and not horde.nav.is_walkable_at(file.to + (file.to - file.from).normalized() * 1.2) or file.from.distance_to(file.to) > 25.0)
		var taken: Array[int] = [0]
		await _wait_for(func() -> bool:
			var files: Array[Node] = _find_all("DeadFile")
			if files.is_empty():
				return true
			taken[0] = (files[0] as DeadFile).taken_count
			return false, 700)
		await frames(20)
		check("they take enemies with them", taken[0] >= 6 and taken[0] <= 16, "%d" % taken[0])
		check("nobody they hold comes back", horde.get_count() <= before - taken[0], "%d of %d left" % [horde.get_count(), before])
		check("the dead are gone", army.get_count() == 0)
		check("everybody is safe", _is_everybody_safe())
		brute = _find_brute()
		check("a brute is trampled, not taken", brute != -1 and _loss(brute) > 0.0)
		await clear_horde()
		ability.set("_cooldown_left", 0.03)
	while army.get_count() < 45:
		army.raise_passing(OPEN_GROUND, 30.0, &"raise_warrior")
	for n in 20:
		_spawn_still(SPOT + _around(n, 20, 1.5))
	await frames(40)
	check("it waits until there is room", _find_all("DeadFile").is_empty())
	for summon in army.summons.duplicate():
		army.dismiss(summon)
	await _wait_for(func() -> bool: return not _find_all("DeadFile").is_empty(), 200)
	await frames(100)
	for file in _find_all("DeadFile"):
		file.free()
	await frames(20)
	check("cut short, it lets them all go", army.get_count() == 0 and _is_everybody_safe())


func _test_skill() -> void:
	section("Down Together")
	await _start()
	TrainingBuild.set_class(player, &"rift_summoner", 1)
	await frames(5)
	check("Rift Summoner carries it", player.skills.get_skill(PRIMARY).definition.id == &"down_together")
	for again in 3:
		await _clear_army()
		await clear_horde()
		for n in 8:
			army.raise_passing(OPEN_GROUND + _around(n, 8, 3.0), 60.0, &"raise_warrior")
		await frames(46)
		for n in 16:
			_spawn_still(OPEN_GROUND + _around(n, 16, 4.6))
		var target: Vector3 = SkillAim.get_ground_point(player, 22.0)
		var brute: int = _spawn_brute(target)
		horde.agents.speeds[brute] = 0.0
		await frames(2)
		_press()
		await frames(50)
		var fall: LegionFall = _find_all("LegionFall")[0] as LegionFall
		check("press %d: each takes one enemy down" % (again + 1), fall.taken_count >= 7 and fall.taken_count <= 8, "%d" % fall.taken_count)
		check("nobody is seen for a moment", rift.held_count == fall.taken_count)
		await _wait_for(func() -> bool: return _find_all("LegionFall").is_empty(), 250)
		brute = _find_brute()
		check("the landing hurts what stands there", brute != -1 and _loss(brute) > 45.0, "%.0f damage" % _loss(brute))
		check("all of them are back", horde.get_count() == 17 and army.get_count() == 8 and rift.held_count == 0, "%d and %d" % [horde.get_count(), army.get_count()])
		check("on open floor", _is_everybody_safe() and _is_army_safe())
	await _clear_army()
	await clear_horde()
	_press()
	await frames(5)
	check("without an army, three of the passing dead", army.get_count() == 3)
	await frames(10)
	for fall in _find_all("LegionFall"):
		fall.free()
	await frames(60)
	check("cut short, they stand on the floor again", _is_army_safe() and rift.held_count == 0)


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _start()
		TrainingBuild.set_class(player, &"rift_summoner", tier)
		await frames(5)
		for n in 6:
			army.raise_passing(OPEN_GROUND + _around(n, 6, 3.0), 60.0, &"raise_warrior")
		await frames(46)
		for n in 12:
			_spawn_still(OPEN_GROUND + _around(n, 12, 4.6))
		_press()
		await frames(10)
		var woken: Array[int] = [0]
		var graves: Array[int] = [0]
		await _wait_for(func() -> bool:
			for node in _find_all("LegionFall"):
				woken[0] = maxi(woken[0], (node as LegionFall).woken_count)
			graves[0] = maxi(graves[0], army.graves.count())
			return _find_all("LegionFall").is_empty(), 300)
		check("tier %d: graves stay open: %s" % [tier, tier >= 3], graves[0] == (6 if tier >= 3 else 0), "%d" % graves[0])
		check("tier %d: the dead climb out of them: %s" % [tier, tier == 5], woken[0] == (6 if tier == 5 else 0), "%d" % woken[0])
		check("tier %d: everybody is safe" % tier, _is_everybody_safe() and _is_army_safe())
	check("it ends as Emperor of Every Grave", player.classes.get_display_name() == "Emperor of Every Grave")
	await _start()


func _start() -> void:
	for kind in _MINE:
		for node in _find_all(kind):
			node.free()
	await _reset()
	await _clear_army()
	army.graves.clear()
	player.souls.spend(player.souls.current)
	TrainingBuild.unlock_fusion(player, &"rift_legion")
	player.traits.add(&"rift_legion")
	await frames(4)
	# The Fusion may have brought its new ability along.
	remove_abilities()
	rule.roads.travel_count = 0
	rule.roads.catch_count = 0


## A grave that stays open for the whole test.
func _dig(at: Vector3) -> Grave:
	var grave: Grave = army.graves.add(at, WARRIOR)
	grave.time_left = 120.0
	return grave


func _count_fares() -> int:
	return army.summons.reduce(func(sum: int, dead: Summon) -> int: return sum + int(dead.source == &"rift_portal"), 0)


func _clear_army() -> void:
	for summon in army.summons.duplicate():
		army.dismiss(summon)
	await frames(2)


func _take(id: StringName, tier: int, form: int, rank: int) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, tier, form, rank, true)
	ability.set("_cooldown_left", 0.03)
	return ability


func _press() -> void:
	player.skills.get_skill(PRIMARY).make_ready()
	player.skills.press(PRIMARY)


func _fists() -> BuriedFists:
	return get_tree().get_first_node_in_group(&"buried_fists") as BuriedFists


## True if every summon on its feet stands on open floor.
func _is_army_safe() -> bool:
	for summon in army.summons:
		if summon.is_up() and (not horde.nav.is_walkable_at(summon.position) or absf(summon.position.y - horde.nav.height_at(summon.position)) > 0.3):
			return false
	return true


func _count_down() -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(horde.bodies.has(index, HordeBodies.Flag.DOWN))
	return count


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _find_brute() -> int:
	for index in horde.get_count():
		if horde.is_agent_heavy(index):
			return index
	return -1


func _loss(index: int) -> float:
	return horde.agents.max_healths[index] - horde.agents.healths[index]


func _sum_losses() -> float:
	var sum: float = 0.0
	for index in horde.get_count():
		sum += _loss(index)
	return sum
