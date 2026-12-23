extends "res://tests/test_harness.gd"
## Tests the Bloodbound Fusion (Blood + Necromancy): its rule, the three
## transformations, the Abomination, Close Ranks and the class line.
## Run with: tests/run_all.sh bloodbound

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const AHEAD: Vector3 = Vector3(0.0, 0.0, -1.0)
const W: ArmySim.Unit = ArmySim.Unit.WARRIOR


func _run_tests() -> void:
	player.souls.trickle_interval = 0.0
	await place(OPEN_GROUND)
	await _test_shared_wounds()
	await _test_raised_with_health()
	await _test_blood_thralls()
	await _test_flesh_colossus()
	await _test_red_grave()
	await _test_abomination()
	await _test_close_ranks()
	await _test_class_line()


func _test_shared_wounds() -> void:
	section("Shared wounds")
	await _reset()
	check("alone the player takes it all", is_equal_approx(_hurt(9.0), 9.0))
	_raise_line(3)
	await frames(50)
	var before: float = _get_army_health()
	check("with an army only two thirds", is_equal_approx(_hurt(9.0), 6.0))
	check("the army takes the rest", is_equal_approx(before - _get_army_health(), 3.0), "%.1f" % (before - _get_army_health()))
	player.traits.remove(&"bloodbound")
	await frames(2)
	check("without the Fusion nothing is shared", is_equal_approx(_hurt(9.0), 9.0))


func _test_raised_with_health() -> void:
	section("Raised with health")
	await _reset()
	give(&"raise_dead")
	await frames(80)
	player.souls.current = 1
	army.summons[0].health = 0.0
	var full: float = health.get_current_health()
	var is_back: bool = await _wait_for(func() -> bool: return army.count_of(W) == 1, 90)
	check("a warrior is raised without the Souls for it", is_back and player.souls.current == 0)
	check("the player pays the rest", is_equal_approx(full - health.get_current_health(), health.max_health * 0.015), "%.2f" % (full - health.get_current_health()))
	health.spend(health.get_current_health() - health.max_health * 0.3)
	army.summons[0].health = 0.0
	await frames(200)
	check("never below 30% health", army.count_of(W) == 0 and health.get_ratio() > 0.299)


func _test_blood_thralls() -> void:
	section("Blood Thralls")
	await _reset()
	_set_fusion_ability(&"raise_dead")
	var enemy: int = spawn_tough(OPEN_GROUND + AHEAD * 2.5)
	horde.agents.speeds[enemy] = 0.0
	check("their strikes open wounds", await _wait_for(func() -> bool: return horde.get_count() > 0 and horde.wounds.get_count(0) > 0, 300))
	await clear_horde()
	health.spend(50.0)
	var before: float = health.get_current_health()
	for n in 6:
		horde.spawn(0, OPEN_GROUND + Vector3(n - 2.5, 0.0, -3.0))
		horde.agents.healths[horde.get_count() - 1] = 1.0
	check("their kills heal the player", await _wait_for(func() -> bool: return health.get_current_health() > before, 300))


func _test_flesh_colossus() -> void:
	section("Flesh Colossus")
	await _reset()
	_set_fusion_ability(&"bone_colossus")
	await frames(120)
	var giant: Summon = army.summons[0]
	giant.health = giant.max_health * 0.4
	var before: float = giant.health
	var pool: Vector3 = giant.position + Vector3(6.0, 0.0, 0.0)
	SpilledBlood.of(self).spill(pool, 1.5)
	var start: float = giant.position.distance_to(pool)
	await _wait_for(func() -> bool: return giant.health > before, 200)
	check("it wades to the blood", giant.position.distance_to(pool) < start - 1.0)
	check("and drinks it to heal", giant.health > before)


func _test_red_grave() -> void:
	section("Red Grave")
	await _reset()
	_set_fusion_ability(&"crimson_pool")
	spawn_tough(OPEN_GROUND + AHEAD * 5.0)
	var pools: Callable = func() -> bool: return _find_child(CrimsonPoolZone) != null
	await _wait_for(pools, 200)
	silence_abilities()
	var pool: CrimsonPoolZone = _find_child(CrimsonPoolZone) as CrimsonPoolZone
	for n in 21:
		if n == 9:
			await frames(3)
			check("nine dead raise nobody", army.get_count() == 0)
		_kill_at(pool.global_position)
	await frames(4)
	check("twenty dead raise two warriors", army.count_of(W) == 2, "%d" % army.count_of(W))
	_kill_at(pool.global_position + Vector3.RIGHT * 9.0)
	_raise_line(ArmySim.MAX_STANDING)
	for n in 12:
		_kill_at(pool.global_position)
	await frames(4)
	check("never more than the army's limit", army.count_standing() == ArmySim.MAX_STANDING)


func _test_abomination() -> void:
	section("Abomination")
	await _reset()
	SpilledBlood.of(self).spill(OPEN_GROUND + AHEAD * 3.0, 2.0)
	var wet: int = SpilledBlood.of(self).get_count()
	give(&"abomination")
	for n in 40:
		horde.spawn(0, OPEN_GROUND + Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-9.0, -5.0)))
	check("it rises", await _wait_for(func() -> bool: return army.get_count() == 1, 120))
	check("out of the spilled blood", SpilledBlood.of(self).get_count() < wet)
	var giant: Summon = army.summons[0]
	var first: float = giant.type.body_scale
	check("it grows as it kills", await _wait_for(func() -> bool: return giant.type.body_scale > first + 0.2, 600), "%.2f to %.2f" % [first, giant.type.body_scale])
	check("its damage has its own name", player.damage_log.get_amount(&"abomination") > 0.0)
	for n in 60:
		_kill_at(OPEN_GROUND + AHEAD * 20.0, &"abomination")
	check("up to twice its size", is_equal_approx(giant.type.body_scale, 3.0), "%.2f" % giant.type.body_scale)
	giant.life_left = 0.05
	await frames(10)
	check("then it falls apart", army.get_count() == 0 and _find_child(AbominationBody) == null)


func _test_close_ranks() -> void:
	section("Close Ranks")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"close_ranks"))
	_use_skill()
	check("with no army three thralls rise", army.get_count() == 3, "%d" % army.get_count())
	await frames(40)
	check("they bear all the damage", _hurt(9.0) == 0.0)
	await _wait_for(func() -> bool: return army.get_count() == 0, 420)
	check("and crumble again", army.get_count() == 0)

	await _reset()
	for n in 12:
		army.raise(W, OPEN_GROUND + Vector3(n - 5.5, 0.0, 6.0))
	army.raise(ArmySim.Unit.COLOSSUS, OPEN_GROUND + Vector3(0.0, 0.0, -7.0))
	await frames(50)
	_use_skill()
	await frames(70)
	check("the army stands in a ring", _count_near(4.6) == 12 and _count_sides() == 4, "%d near, %d sides" % [_count_near(4.6), _count_sides()])
	check("the giant stands just outside it", _count_near(6.2) == 13, "%d" % _count_near(6.2))
	await place(OPEN_GROUND + Vector3(6.0, 0.0, 0.0))
	await frames(60)
	check("the ring moves with the player", _count_near(6.4) == 13, "%d" % _count_near(6.4))
	var before: float = _get_army_health()
	check("the army takes everything", _hurt(26.0) == 0.0 and before - _get_army_health() > 25.0)
	for n in 24:
		spawn_tough(player.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 24.0) * 7.0)
	var ranks: ClosedRanks = ClosedRanks.of(army)
	await _wait_for(func() -> bool: return not ranks.is_closed(), 300)
	await frames(24)
	check("the survivors charge outward", player.damage_log.get_amount(&"close_ranks") > 0.0 and _count_near(4.6) < 5, "%d near" % _count_near(4.6))
	await frames(40)
	check("and are free again", army.summons.all(func(summon: Summon) -> bool: return not summon.is_led and summon.body.brace == 0.0))


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"bloodbinder", 5)
	check("the class carries Close Ranks", player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"close_ranks")
	check("and its starter's movement skill", player.skills.get_skill(SkillSlots.Slot.MOVEMENT) != null)
	check("it ends as Lord of the Red Host", player.classes.get_display_name() == "Lord of the Red Host")
	_raise_line(8)
	await frames(50)
	_use_skill()
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	check("the skill recovers 40% sooner", is_equal_approx(skill._cooldown_left, skill.value("cooldown") * 0.6))
	await frames(40)
	SpilledBlood.of(self).drink(Vector3.ZERO, 200.0)
	SpilledBlood.of(self).spill(player.global_position, 1.6)
	var fallen: Summon = army.summons[0]
	fallen.health = 0.0
	await frames(2)
	check("Woven Flesh sews one together", fallen.is_alive() and army.summons.has(fallen))
	await frames(40)
	fallen.health = 0.0
	await frames(2)
	check("only once", not army.summons.has(fallen))
	var standing: int = army.count_standing()
	for n in 40:
		horde.spawn(0, player.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 40.0) * 6.0)
		horde.agents.healths[horde.get_count() - 1] = 1.0
		horde.agents.speeds[horde.get_count() - 1] = 0.0
	var ranks: ClosedRanks = ClosedRanks.of(army)
	ranks._time_left = 0.02
	await frames(50)
	var thralls: int = army.get_count() - standing
	check("the slain get up as the Red Host", thralls > 0 and thralls <= 12, "%d thralls" % thralls)
	await _reset()


func _use_skill() -> void:
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()


## Hits the player. Returns the health they lost.
func _hurt(amount: float) -> float:
	health.set("_blocked_until_tick", 0)
	health.invulnerable = false
	var before: float = health.get_current_health()
	health.take_damage(amount)
	health.invulnerable = true
	var lost: float = before - health.get_current_health()
	health.heal(1000.0)
	return lost


func _wait_for(is_done: Callable, ticks: int) -> bool:
	for n in ticks:
		if is_done.call():
			return true
		await physics_frame
	return is_done.call()


func _kill_at(position: Vector3, source: StringName = &"test") -> void:
	horde.spawn(0, position)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 10000.0
	hit.source = source
	horde.damage_agent(horde.get_count() - 1, hit, AHEAD)


## The ability at Epic, with its Bloodbound transformation.
func _set_fusion_ability(id: StringName) -> void:
	TrainingBuild.set_ability(player, id, AbilityTier.Tier.EPIC, 0, 1, true)


func _raise_line(amount: int) -> void:
	for n in amount:
		army.raise(W, OPEN_GROUND + Vector3((n - (amount - 1) * 0.5) * 0.5, 0.0, 1.5))


func _get_army_health() -> float:
	var total: float = 0.0
	for summon in army.summons:
		total += summon.health
	return total


func _count_near(reach: float) -> int:
	var total: int = 0
	for summon in army.summons:
		total += int(summon.position.distance_to(player.global_position) <= reach)
	return total


## On how many of its four sides the player has somebody.
func _count_sides() -> int:
	var sides: Dictionary = {}
	for summon in army.summons:
		var way: Vector3 = summon.position - player.global_position
		sides[Vector2(signf(way.x), signf(way.z))] = true
	return sides.size()


func _find_child(kind: Script) -> Node:
	for child in arena.get_children():
		if is_instance_of(child, kind) and not child.is_queued_for_deletion():
			return child
	return null


## An empty arena, no army, and a player with nothing but the Fusion.
func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	player.traits.add(&"bloodbound")
	TrainingBuild.unlock_fusion(player, &"bloodbound")
	await frames(2)
	await clear_horde()
	while army.get_count() > 0:
		army.dismiss(army.summons[0])
	army.graves.clear()
	SpilledBlood.of(self).drink(Vector3.ZERO, 200.0)
	health.heal(1000.0)
	player.damage_log.set_totals({})
	await place(OPEN_GROUND)
