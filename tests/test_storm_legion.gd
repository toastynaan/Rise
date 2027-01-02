extends "res://tests/test_harness.gd"
## Tests the Storm Legion Fusion (Lightning + Necromancy): graves that
## lightning wakes and the limits, Galvanized summons, the three
## transformations, Wild Hunt, Breath of Life and the class line.
## Run with: tests/run_all.sh storm_legion

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const BRUTE: int = 1
const WARRIOR: ArmySim.Unit = ArmySim.Unit.WARRIOR

var shock: ShockRules


func _run_tests() -> void:
	shock = ShockRules.find(self)
	player.souls.trickle_interval = 0.0
	await _test_rule()
	await _test_galvanized()
	await _test_waking_storm()
	await _test_living_mast()
	await _test_thunder_knife()
	await _test_wild_hunt()
	await _test_breath_of_life()
	await _test_class_line()


func _test_rule() -> void:
	section("Lightning wakes graves")
	await _reset()
	army.recruiter.set_need(WARRIOR, 3, 3)
	var foe: Foe = _foe(_spawn_still(Vector3(0.0, 0.0, -6.0)))
	army.graves.add(Vector3(1.0, 0.0, -6.0), WARRIOR)
	army.graves.add(Vector3(-1.5, 0.0, -6.0), WARRIOR)
	army.graves.add(Vector3(6.0, 0.0, -6.0), WARRIOR)
	_hit(foe)
	await frames(3)
	check("a strike beside a grave wakes it, for free", army.count_of(WARRIOR) == 1 and army.graves.count() == 2)
	check("the summon is Galvanized", _rule().galvanized.count() == 1)
	_hit(foe)
	await frames(3)
	check("one every half second", army.count_of(WARRIOR) == 1)
	await frames(32)
	_hit(foe)
	await frames(3)
	check("then the next", army.count_of(WARRIOR) == 2)
	await frames(32)
	LightningFx.strike(self, Vector3(6.0, 0.0, -5.0), 1.0)
	await frames(3)
	check("a bolt that hits nobody wakes one too", army.count_of(WARRIOR) == 3)
	army.graves.add(Vector3(0.0, 0.0, -7.0), WARRIOR)
	await frames(32)
	_hit(foe)
	await frames(3)
	check("with nobody missing a passing body climbs out", army.count_of(WARRIOR) == 3 and army.get_count() == 4)
	while army.get_count() < ArmySim.MAX_BODIES:
		army.raise_passing(OPEN_GROUND, 20.0, &"raise_warrior")
	army.graves.add(Vector3(0.0, 0.0, -7.0), WARRIOR)
	await frames(32)
	_hit(foe)
	await frames(3)
	check("a full army wakes nobody", army.get_count() == ArmySim.MAX_BODIES and army.graves.count() == 1)
	army.recruiter.set_need(WARRIOR, 0, 3)


func _test_galvanized() -> void:
	section("Galvanized")
	await _reset()
	var summon: Summon = army.raise_passing(OPEN_GROUND + Vector3(0.0, 0.0, -2.0), 20.0, &"raise_warrior")
	await frames(50)
	var foe: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -9.0)))
	await frames(2)
	_rule().galvanized.charge(summon, 5.0)
	await _until(func() -> bool: return foe.get_health_share() < 1.0, 60)
	check("it leaps at an enemy 7 m away", summon.position.distance_to(foe.get_position()) < 2.0 and _rule().galvanized.leap_count > 0)
	check("and leaves it Shocked", shock.is_foe_shocked(foe))
	check("it moves twice as fast", summon.haste == 2.0)
	await _until(func() -> bool: return _rule().galvanized.count() == 0, 330)
	check("for five seconds", summon.haste == 1.0 and summon.shock_power == 0.0 and not summon.is_led)


func _test_waking_storm() -> void:
	section("Waking Storm")
	await _reset()
	for n in 8:
		_spawn_still(OPEN_GROUND + Vector3(-7.0 + n * 0.3, 0.0, -5.0))
	for n in 3:
		army.graves.add(OPEN_GROUND + Vector3(7.0, 0.0, -4.0 - n * 1.6), WARRIOR)
	_spawn_still(OPEN_GROUND + Vector3(8.0, 0.0, -8.5))
	_take(&"lightning_strike", 3)
	await _until(func() -> bool: return _find("StormCloud") != null, 200)
	var cloud: StormCloud = _find("StormCloud")
	check("the storm opens over the graves", cloud != null and cloud.global_position.x > 5.0)
	remove_abilities()
	await _until(func() -> bool: return army.graves.count() < 3, 150)
	check("and wakes them", army.graves.count() < 3 and army.get_count() > 0)
	cloud.queue_free()


func _test_living_mast() -> void:
	section("Living Mast")
	await _reset()
	player.souls.add(50)
	_take(&"bone_colossus", 3)
	await _until(func() -> bool: return army.count_of(ArmySim.Unit.COLOSSUS) > 0, 300)
	await frames(60)
	var giant: Summon = _find_unit(ArmySim.Unit.COLOSSUS)
	for n in 6:
		_spawn_still(giant.position + Vector3(cos(n * TAU / 6.0), 0.0, sin(n * TAU / 6.0)) * 1.3)
	await _until(func() -> bool: return LivingMast.find(self, player.global_position, 14.0) != null, 120)
	var mast: Summon = LivingMast.find(self, player.global_position, 14.0)
	check("a Colossus that holds somebody draws the bolt", mast != null)
	if mast == null:
		return
	var held: Array[Foe] = LivingMast._get_held(army, mast)
	var health: float = mast.health
	var hit: HitInfo = LightningRules.make_hit(player, &"lightning_strike", 10.0, 0.0, 5.0)
	LivingMast.strike(self, mast, hit)
	check("everyone it holds is struck", held.all(func(foe: Foe) -> bool: return foe.get_health_share() < 1.0 and shock.is_foe_shocked(foe)), "%d held" % held.size())
	check("it takes no harm", mast.health == health)


func _test_thunder_knife() -> void:
	section("Thunder Knife")
	await _reset()
	player.souls.add(50)
	var line: Array[Foe] = []
	for n in 6:
		line.append(_foe(_spawn_still(OPEN_GROUND + Vector3(n % 2 * 1.5, 0.0, -3.0 - n * 1.6))))
		shock.shock(line[n].get_index(), 20.0, 1.0)
	var target: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -12.5), BRUTE))
	horde.agents.healths[target.get_index()] = TOUGH * 3.0
	horde.agents.max_healths[target.get_index()] = TOUGH * 3.0
	_take(&"raise_rogue", 3)
	await _until(func() -> bool: return target.get_health_share() < 1.0, 500)
	remove_abilities()
	var stabbed: int = 0
	for foe in line:
		stabbed += int(foe.get_health_share() < 0.9999)
	check("it stabs its target", target.get_health_share() < 1.0)
	check("and Shocked enemies on the way", stabbed >= 4, "%d of 6" % stabbed)


func _test_wild_hunt() -> void:
	section("Wild Hunt")
	await _reset()
	army.graves.add(OPEN_GROUND + Vector3(-6.0, 0.0, -5.0), WARRIOR)
	army.graves.add(OPEN_GROUND + Vector3(6.0, 0.0, -5.0), WARRIOR)
	var between: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -5.0)))
	_take(&"wild_hunt", 0)
	await _until(func() -> bool: return _find("HuntRide") != null, 250)
	remove_abilities()
	check("four riders set out as passing dead", army.summons.filter(func(one: Summon) -> bool: return one.is_passing()).size() == 4)
	await _until(func() -> bool: return _find("HuntRide") == null, 500)
	check("they trample and Shock whoever is in the way", between.get_health_share() < 1.0)
	check("wake every grave", army.graves.count() == 0)
	check("and are gone at the end", army.summons.filter(func(one: Summon) -> bool: return one.is_led).is_empty() and army.get_count() == 2, "%d in the army" % army.get_count())
	await _reset()
	var group: Array[Foe] = []
	for n in 9:
		group.append(_foe(_spawn_still(OPEN_GROUND + Vector3(n % 3 - 1.0, 0.0, -7.0 - n / 3))))
	_take(&"wild_hunt", 0)
	await _until(func() -> bool: return _find("HuntRide") != null, 250)
	remove_abilities()
	await _until(func() -> bool: return _find("HuntRide") == null, 500)
	check("with no graves they ride through the group", group.filter(func(foe: Foe) -> bool: return foe.get_health_share() < 1.0).size() >= 6)


func _test_breath_of_life() -> void:
	section("Breath of Life")
	await _reset()
	TrainingBuild.set_class(player, &"galvanist", 1)
	var place: Vector3 = SkillAim.get_ground_point(player, 20.0)
	for n in 12:
		var index: int = _spawn_still(place + Vector3(cos(n), 0.0, sin(n)) * 1.6)
		horde.agents.healths[index] = 1.0
	army.graves.add(place + Vector3(4.0, 0.0, 0.0), WARRIOR)
	army.graves.add(place + Vector3(-4.0, 0.0, 0.0), WARRIOR)
	var friend: Summon = army.raise_passing(place + Vector3(0.0, 0.0, 4.5), 30.0, &"raise_warrior")
	await frames(50)
	await _press()
	await frames(3)
	check("eight of the killed sit up, and both graves wake", army.get_count() == 11, "%d in the army" % army.get_count())
	check("all Galvanized, those already there too", _rule().galvanized.count() == 11 and _rule().galvanized.has(friend))
	await frames(600)
	check("they crumble again", army.get_count() <= 1)


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"galvanist", 3)
	var first: Summon = army.raise_passing(OPEN_GROUND + Vector3(2.0, 0.0, 0.0), 30.0, &"raise_warrior")
	var second: Summon = army.raise_passing(OPEN_GROUND + Vector3(-3.0, 0.0, 0.0), 30.0, &"raise_warrior")
	await frames(50)
	_rule().galvanized.charge(first, 0.2)
	await frames(20)
	check("Epic: a charge passes to the next summon", _rule().galvanized.has(second) and not _rule().galvanized.has(first))
	await _reset()
	TrainingBuild.set_class(player, &"galvanist", 5)
	await _press()
	await frames(3)
	check("Mythic: a storm goes with the player", _find("WakingSky") != null)
	for n in 24:
		var index: int = _spawn_still(OPEN_GROUND + Vector3(n % 6 * 1.2 - 3.0, 0.0, -4.0 - n / 6 * 1.2))
		horde.agents.healths[index] = 1.0
	await _until(func() -> bool: return army.get_count() >= 3, 300)
	check("and those it kills sit up", army.get_count() >= 3)
	await _until(func() -> bool: return _find("WakingSky") == null, 700)
	check("until it passes", _find("WakingSky") == null)
	TrainingBuild.clear_class(player)


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"storm_legion")
	await clear_horde()
	for summon in army.summons.duplicate():
		army.dismiss(summon)
	army.graves.clear()
	player.souls.spend(player.souls.current)
	await frames(65)
	place(OPEN_GROUND)
	await frames(6)


func _take(id: StringName, tier: int) -> void:
	TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _press() -> void:
	await frames(3)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()


func _hit(foe: Foe) -> void:
	var hit: HitInfo = HitInfo.new()
	hit.damage = 10.0
	hit.school = Schools.School.LIGHTNING
	foe.strike(hit, Vector3.ZERO)


func _foe(index: int) -> Foe:
	return Foe.from_swarm(horde, index)


func _find(kind: String) -> Node:
	for node in arena.find_children("*", kind, true, false):
		if not node.is_queued_for_deletion():
			return node
	return null


func _spawn_still(at: Vector3, type: int = 0) -> int:
	horde.spawn(type, at)
	var index: int = horde.get_count() - 1
	horde.agents.speeds[index] = 0.0
	horde.agents.healths[index] = TOUGH
	horde.agents.max_healths[index] = TOUGH
	return index


func _until(is_done: Callable, most: int) -> void:
	for n in most:
		if is_done.call():
			return
		await physics_frame


func _rule() -> StormLegionRule:
	return StormLegionRule.of(self)


func _find_unit(unit: int) -> Summon:
	for summon in army.summons:
		if summon.unit == unit:
			return summon
	return null
