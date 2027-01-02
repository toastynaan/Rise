extends "res://tests/test_harness.gd"
## Tests the Deathblade Fusion (Necromancy + Blade): its rule, the three
## transformations, Field of Swords, As One and the class line.
## Run with: tests/run_all.sh deathblade

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const AHEAD: Vector3 = Vector3(0.0, 0.0, -1.0)
const W: ArmySim.Unit = ArmySim.Unit.WARRIOR


func _run_tests() -> void:
	player.souls.trickle_interval = 0.0
	await place(OPEN_GROUND)
	await _test_copies()
	await _test_two_sides()
	await _test_crossing_swords()
	await _test_two_executioners()
	await _test_blade_in_the_back()
	await _test_field_of_swords()
	await _test_as_one()
	await _test_class_line()


func _test_copies() -> void:
	section("The same cut")
	for id: StringName in [&"severing_slash", &"cross_slash", &"cleave", &"blade_orbit", &"phantom_blades"]:
		await _reset()
		_raise_line(5, 0.8)
		await frames(50)
		var enemy: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -1.5))
		give(id)
		silence_abilities()
		# The enemy stands still, so only the cut can come to it.
		horde.agents.speeds[enemy] = 0.0
		await frames(2)
		player.offense.report_cut(AHEAD, player.loadout.get_abilities()[0])
		var copied: int = _count_copies()
		player.offense.set("_cut_signal_wait", 0.0)
		player.offense.report_cut(AHEAD, player.loadout.get_abilities()[0])
		check("three summons copy %s" % id, copied == 3 and _count_copies() == 3, "%d copies" % copied)
		await frames(12)
		check("a copy of %s deals damage" % id, player.damage_log.get_amount(id) > 0.0)


func _test_two_sides() -> void:
	section("Cut from two sides")
	await _reset()
	var enemy: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
	var heavy: int = horde.get_count()
	horde.spawn(1, OPEN_GROUND + Vector3(5.0, 0.0, -4.0))
	await frames(2)
	_cut_agent(enemy, AHEAD)
	_cut_agent(enemy, AHEAD)
	check("two cuts from one side take nothing", not horde.bodies.has(enemy, HordeBodies.Flag.MAIMED))
	_cut_agent(enemy, -AHEAD)
	check("a cut from the other side takes an arm", horde.bodies.has(enemy, HordeBodies.Flag.MAIMED) and not horde.bodies.has(enemy, HordeBodies.Flag.FELLED))
	_cut_agent(enemy, AHEAD)
	check("not again at once", not horde.bodies.has(enemy, HordeBodies.Flag.FELLED))
	await frames(185)
	_cut_agent(enemy, AHEAD)
	_cut_agent(enemy, -AHEAD)
	check("three seconds later it takes a leg", horde.bodies.has(enemy, HordeBodies.Flag.FELLED))
	_cut_agent(heavy, AHEAD)
	_cut_agent(heavy, -AHEAD)
	check("a heavy enemy keeps its limbs", horde.agents.body_flags[heavy] & HordeBodies.Flag.MAIMED == 0)


func _test_crossing_swords() -> void:
	section("Crossing Swords")
	await _reset()
	_raise_line(4, 1.0)
	await frames(50)
	_spawn_crowd(14)
	_set_fusion_ability(&"cross_slash")
	await frames(75)
	silence_abilities()
	var behind: int = 0
	var middle: Vector3 = Vector3.ZERO
	for index in horde.get_count():
		middle += horde.get_agent_position(index) / horde.get_count()
	for summon in army.summons:
		if summon.position.z < middle.z - 1.5:
			behind += 1
	check("two warriors stand behind the crowd", behind == 2, "%d" % behind)
	await frames(30)
	check("they are free again", _count_led() == 0)


func _test_two_executioners() -> void:
	section("Two Executioners")
	for is_boss: bool in [false, true]:
		await _reset()
		army.raise(W, OPEN_GROUND + Vector3(3.0, 0.0, -5.0))
		await frames(50)
		var target: Vector3 = OPEN_GROUND + Vector3(0.0, 0.0, -4.0)
		var boss: BigEnemy
		if is_boss:
			boss = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
			boss.position = target
			arena.add_child(boss)
			boss.health.take_damage(boss.health.max_health * 0.4)
		else:
			horde.spawn(1, target)
			horde.agents.max_healths[0] = TOUGH
			horde.agents.healths[0] = TOUGH * 0.6
		_set_fusion_ability(&"cleave")
		army.summons[0].damage_scale = 0.0
		army.summons[0].attack_wait = 100.0
		await frames(50)
		silence_abilities()
		var sides: int = boss.openings if is_boss else horde.agents.openings[0]
		check("%s loses armor on two sides at once" % ("a boss" if is_boss else "a heavy enemy"), _count_bits(sides) == 2, "%d sides" % _count_bits(sides))
		if is_boss:
			boss.free()


func _test_blade_in_the_back() -> void:
	section("Blade in the Back")
	await _reset()
	_set_fusion_ability(&"raise_rogue")
	var enemy: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -5.0))
	horde.agents.speeds[enemy] = 0.0
	var ticks_up: int = 0
	var was_behind: bool = false
	var last_copy: int = 0
	for n in 330:
		await physics_frame
		if n % 30 == 0:
			player.offense.report_cut(AHEAD)
		for summon in army.summons:
			if summon.is_up() and not summon.is_unseen and summon.unit == ArmySim.Unit.ASSASSIN:
				ticks_up += 1
				was_behind = was_behind or summon.position.z < OPEN_GROUND.z - 5.5
				last_copy = maxi(last_copy, summon.copied_at)
	check("the assassin stays behind its target", ticks_up > 110 and was_behind, "%d ticks" % ticks_up)
	check("it copies the player's cut from there", last_copy > 0)
	check("and is unseen again after", ticks_up < 300, "%d ticks" % ticks_up)


func _test_field_of_swords() -> void:
	section("Field of Swords")
	await _reset()
	give(&"field_of_swords", 0, 0, 0)
	_spawn_crowd(30)
	for index in horde.get_count():
		horde.agents.speeds[index] = 0.0
	await frames(75)
	var field: SwordField = _find_field()
	check("the swords stand in the floor", field != null)
	check("they wait for the player's cut", player.damage_log.get_amount(&"field_of_swords") == 0.0)
	for swing in 2:
		var before: float = player.damage_log.get_amount(&"field_of_swords")
		player.offense.set("_cut_signal_wait", 0.0)
		player.offense.report_cut(AHEAD)
		await frames(60)
		check("swing %d hurts the crowd" % (swing + 1), player.damage_log.get_amount(&"field_of_swords") > before)
	await frames(40)
	check("after two swings they sink", not is_instance_valid(field))


func _test_as_one() -> void:
	section("As One")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"as_one"))
	_spawn_crowd(20)
	await _use_skill()
	check("with no army four of the dead rise", army.get_count() == 4, "%d" % army.get_count())
	check("the cut lands", player.damage_log.get_amount(&"as_one") > 0.0)

	await _reset()
	_raise_line(6, 0.4)
	await frames(50)
	for summon in army.summons:
		summon.position = OPEN_GROUND + Vector3(0.0, 0.0, -1.0)
	var enemy: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -5.0))
	horde.agents.speeds[enemy] = 0.0
	var cuts: ParallelCuts = ParallelCuts.new(army, AHEAD)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 100.0
	for summon in army.summons:
		cuts.add(OPEN_GROUND, 8.0, 0.9, hit)
	await frames(2)
	var before: float = horde.get_agent_health(enemy)
	cuts.strike(3)
	check("one enemy is cut by three at most", is_equal_approx(before - horde.get_agent_health(enemy), 300.0), "%.0f" % (before - horde.get_agent_health(enemy)))
	await _use_skill()
	check("the army is let go afterwards", _count_led() == 0 and army.get_count() == 6)


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"deathblade", 5)
	check("the class carries As One", player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"as_one")
	check("it ends as The Thousand Silent Blades", player.classes.get_display_name() == "The Thousand Silent Blades")
	for n in 5:
		army.graves.add(OPEN_GROUND + Vector3(n * 2.0 - 4.0, 0.0, 1.0))
	_spawn_crowd(20)
	await _use_skill()
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	check("every open grave gives out one of the dead", army.graves.count() == 0 and army.get_count() == 5, "%d dead" % army.get_count())
	check("the skill recovers 40% sooner", skill._cooldown_left < skill.value("cooldown") * 0.6)
	while army.get_count() > 0:
		army.dismiss(army.summons[0])
	var before: float = player.damage_log.get_amount(&"as_one")
	await frames(60)
	check("a second later the cut is answered", player.damage_log.get_amount(&"as_one") > before)
	await _reset()


func _use_skill() -> void:
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()
	await frames(34)


## The ability at Epic, with its Deathblade transformation.
func _set_fusion_ability(id: StringName) -> void:
	TrainingBuild.set_ability(player, id, AbilityTier.Tier.EPIC, 0, 1, true)


func _raise_line(amount: int, gap: float) -> void:
	for n in amount:
		army.raise(W, OPEN_GROUND + Vector3((n - (amount - 1) * 0.5) * gap, 0.0, 1.0))


func _spawn_crowd(amount: int) -> void:
	for n in amount:
		var angle: float = n * 2.4
		spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -5.0) + Vector3(cos(angle), 0.0, sin(angle)) * sqrt(n) * 0.55)


func _cut_agent(index: int, direction: Vector3) -> void:
	var hit: HitInfo = HitInfo.new()
	hit.kind = HitInfo.Kind.CUT
	hit.damage = 1.0
	horde.damage_agent(index, hit, direction)


func _count_copies() -> int:
	var total: int = 0
	for summon in army.summons:
		if summon.copied_at > 0:
			total += 1
	return total


func _count_led() -> int:
	var total: int = 0
	for summon in army.summons:
		if summon.is_led:
			total += 1
	return total


func _count_up(unit: int) -> int:
	var total: int = 0
	for summon in army.summons:
		if summon.unit == unit and summon.is_up():
			total += 1
	return total


func _count_bits(number: int) -> int:
	var total: int = 0
	while number > 0:
		total += number & 1
		number >>= 1
	return total


func _find_field() -> SwordField:
	for child in arena.get_children():
		if child is SwordField:
			return child as SwordField
	return null


## An empty arena, no army, and a player with nothing but the Fusion.
func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"deathblade")
	await frames(2)
	await clear_horde()
	while army.get_count() > 0:
		army.dismiss(army.summons[0])
	army.graves.clear()
	player.damage_log.set_totals({})
	await place(OPEN_GROUND)
