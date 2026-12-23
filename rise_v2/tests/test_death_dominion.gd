extends "res://tests/test_harness.gd"
## Tests the Death Dominion Fusion (Soul + Necromancy): wraiths and where
## they come from, the three transformations, Long Shadow, Last Order and the
## class line, and that a build of both schools fields an army.
## Run with: tests/run_all.sh death_dominion

const GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)

var marks: MarkRules:
	get:
		return horde.status.marks
var rule: DeathDominionRule:
	get:
		return DeathDominionRule.of(player)


func _run_tests() -> void:
	await _wait_army()
	await _test_rule()
	await _test_wraith()
	await _test_stolen_shadow()
	await _test_open_mouths()
	await _test_chain_gang()
	await _test_long_shadow()
	await _test_last_order()
	await _test_class_line()
	await _test_army()


func _test_rule() -> void:
	section("Every fifth soul")
	await _reset()
	var near: Summon = _raise(GROUND + Vector3(0.0, 0.0, -5.0))
	var far: Summon = _raise(GROUND + Vector3(0.0, 0.0, 12.0))
	var souls: int = player.souls.current
	for n in 4:
		_harvest(GROUND + Vector3(n, 0.0, -9.0))
	await frames(2)
	check("four souls make none", _count_wraiths() == 0)
	_harvest(GROUND + Vector3(0.0, 0.0, -9.0))
	await frames(2)
	check("the fifth turns the summon near", near.is_wraith and not far.is_wraith)
	check("and is not counted", player.souls.current - souls <= 5, "%d" % (player.souls.current - souls))
	for n in 5:
		_harvest(GROUND + Vector3(0.0, 0.0, -30.0))
	await frames(2)
	var risen: Array = army.summons.filter(func(summon: Summon) -> bool: return summon.is_wraith and summon.is_passing())
	check("with no summon near the dead one gets up", risen.size() == 1 and risen[0].position.z < -20.0)
	var count: int = rule.taken_count
	for n in 15:
		_harvest(GROUND, &"last_order")
	await frames(2)
	check("kills by shadows raise nothing", rule.taken_count == count)
	for n in 70:
		_harvest(GROUND + Vector3(n % 7, 0.0, -24.0))
		if n % 5 == 4:
			await frames(2)
	check("eight at most", rule.wraiths.count() == Wraiths.MOST and _count_wraiths() == Wraiths.MOST, "%d" % _count_wraiths())
	await frames(630)
	check("ten seconds each", _count_wraiths() == 0 and near.is_alive() and not near.is_wraith)
	var giant: Summon = _raise(GROUND, ArmySim.Unit.COLOSSUS)
	check("a Colossus does not turn", not rule.wraiths.turn(giant, 5.0))
	player.traits.remove(&"death_dominion")
	await frames(3)
	check("without the Fusion the rule is gone", rule == null)


func _test_wraith() -> void:
	section("What a wraith does")
	await _reset()
	for n in 3:
		await clear_horde()
		for summon in army.summons.duplicate():
			army.dismiss(summon)
		var summon: Summon = _raise(GROUND + Vector3(0.0, 0.0, -3.0))
		summon.health = 1.0
		check("turn %d heals in full" % (n + 1), rule.wraiths.turn(summon, 10.0) and summon.health == summon.max_health)
		var tough: int = _spawn_still(GROUND + Vector3(0.7, 0.0, -4.0))
		var fading: Foe = _spawn_fading(GROUND + Vector3(-0.3, 0.0, -4.2))
		check("it Marks what it strikes", await _wait_for(func() -> bool: return marks.is_marked(tough), 200))
		check("and executes the Fading", await _wait_for(func() -> bool: return not fading.is_alive(), 200) and rule.wraiths.execute_count > 0)
		check("it holds nobody and is not solid", not horde.bodies.has(tough, HordeBodies.Flag.HELD) and not summon.is_solid)
		summon.health = 0.0
		await frames(2)
		check("it leaves a grave", army.graves.count() >= 1 and not army.summons.has(summon))
	var archer: Summon = _raise(GROUND, ArmySim.Unit.ARCHER)
	rule.wraiths.turn(archer, 10.0)
	await clear_horde()
	var target: Foe = _spawn_fading(GROUND + Vector3(0.0, 0.0, -7.0))
	check("an archer too", await _wait_for(func() -> bool: return not target.is_alive(), 240))


func _test_stolen_shadow() -> void:
	section("Stolen Shadow")
	await _reset()
	TrainingBuild.set_ability(player, &"shadow_assassin", 3, 0, 1, true)
	var ability: Ability = player.loadout.get_abilities()[-1]
	for n in 3:
		await clear_horde()
		var brute: int = _spawn_brute(GROUND + Vector3(0.0, 0.0, -6.0))
		for m in 6:
			_spawn_still(GROUND + Vector3(m - 2.5, 0.0, -3.0))
		await frames(20)
		ability._strike_wait = 0.0
		var stands: bool = await _wait_for(func() -> bool: return ability._stolen.get_shadow() != null, 400)
		var shadow: Summon = ability._stolen.get_shadow()
		check("stab %d cuts a shadow loose" % (n + 1), stands)
		if not stands:
			continue
		check("as strong as an Undead Knight", shadow.kind == ArmySim.Kind.KNIGHT)
		await frames(50)
		var before: float = horde.agents.healths[brute]
		check("it fights its owner, not those nearer the player", await _wait_for(func() -> bool: return horde.agents.healths[brute] < before, 200) and shadow.aim.distance_to(horde.agents.positions[brute]) < 0.5)
		check("one at a time", army.summons.filter(func(summon: Summon) -> bool: return summon.source == StolenShadow.SOURCE).size() == 1)
		check("for six seconds", await _wait_for(func() -> bool: return ability._stolen.get_shadow() != shadow, 420))


func _test_open_mouths() -> void:
	section("Open Mouths")
	await _reset()
	TrainingBuild.set_ability(player, &"grave_eruption", 3, 0, 1, true)
	var ability: Ability = player.loadout.get_abilities()[-1]
	for n in 3:
		await clear_horde()
		army.graves.clear()
		ability._cooldown_left = 100.0
		var fading: Array[Foe] = []
		for m in 6:
			fading.append(_spawn_fading(GROUND + Vector3(cos(m), 0.0, sin(m)) + Vector3(0.0, 0.0, -6.0)))
		var strong: int = _spawn_still(GROUND + Vector3(0.0, 0.0, -6.0))
		await frames(3)
		ability._cooldown_left = 0.0
		await frames(3)
		ability._cooldown_left = 100.0
		await frames(35)
		check("eruption %d swallows the Fading" % (n + 1), fading.all(func(foe: Foe) -> bool: return not foe.is_alive()) and horde.agents.healths[strong] > 0.0)
		var grave: Grave = army.graves.find_nearest(GROUND + Vector3(0.0, 0.0, -6.0), 3.0)
		check("the grave is haunted", grave != null and grave.is_haunted)
		var summon: Summon = army.raise_next(ArmySim.Unit.WARRIOR, grave)
		check("who climbs out of it is a wraith", summon.is_wraith)
		army.dismiss(summon)
		await frames(2)


func _test_chain_gang() -> void:
	section("Chain Gang")
	await _reset()
	for n in 3:
		await clear_horde()
		var brute: int = _spawn_brute(GROUND + Vector3(0.0, 0.0, -5.0))
		for m in 5:
			_spawn_still(GROUND + Vector3(m * 1.2 - 2.4, 0.0, -3.5))
		remove_abilities()
		await frames(2)
		TrainingBuild.set_ability(player, &"soul_chains", 3, 0, 5, true)
		var ability: Ability = player.loadout.get_abilities()[0]
		ability._cooldown_left = 0.0
		await frames(5)
		ability._cooldown_left = 100.0
		var chain: SoulChain = arena.get_tree().get_first_node_in_group(SoulChain.GROUP) as SoulChain
		chain.seconds = 5.0
		var bound: int = chain.get_prisoners().size()
		for foe in chain.get_prisoners().duplicate():
			var hit: HitInfo = HitInfo.new()
			hit.damage = TOUGH * 9.0
			hit.is_secondary = true
			foe.strike(hit, Vector3.FORWARD)
		await frames(4)
		check("chain %d: the shackled dead get up" % (n + 1), chain.gang.gang.size() == mini(bound, 5) and bound >= 3, "%d of %d" % [chain.gang.gang.size(), bound])
		var before: float = horde.agents.healths[brute]
		check("and turn on the tough one", await _wait_for(func() -> bool: return horde.agents.healths[brute] < before - 5.0, 200))
		check("until the chain ends", await _wait_for(func() -> bool: return army.summons.filter(func(summon: Summon) -> bool: return summon.source == ChainGang.SOURCE).is_empty(), 400))


func _test_long_shadow() -> void:
	section("Long Shadow")
	await _reset()
	var ability: Ability = player.loadout.get_abilities()[0]
	for n in 3:
		await clear_horde()
		await place(GROUND)
		for summon in army.summons.duplicate():
			army.dismiss(summon)
		ability._cooldown_left = 100.0
		await _wait_for(func() -> bool: return rule.shadows.is_empty(), 400)
		for m in 8:
			_spawn_still(GROUND + Vector3(m % 4 * 0.6 - 0.9, 0.0, -8.0 - m / 4))
		var behind: int = _spawn_still(GROUND + Vector3(0.0, 0.0, 5.0))
		await frames(3)
		ability._cooldown_left = 0.0
		await frames(3)
		ability._cooldown_left = 100.0
		await frames(50)
		var marked: int = 0
		for index in 8:
			marked += int(marks.is_marked(index))
		check("shadow %d Marks who stands in it" % (n + 1), marked == 8 and not marks.is_marked(behind), "%d" % marked)
		var count: int = rule.taken_count
		for m in 3:
			_harvest(GROUND + Vector3(0.0, 0.0, -6.0))
		await frames(2)
		check("every third soul there makes a wraith", rule.taken_count == count + 1 or rule.wraiths.count() == Wraiths.MOST)
		var strip: ShadowStrip = rule.shadows[0]
		var before: Vector3 = strip.way
		Input.action_press("move_right")
		await frames(45)
		Input.action_release("move_right")
		check("it turns as the player runs", before.angle_to(strip.way) > 0.7, "%.2f" % before.angle_to(strip.way))


func _test_last_order() -> void:
	section("Last Order")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"last_order"))
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	_press()
	await frames(2)
	check("with no recent dead three rise", _get_marching().size() == 3)
	for n in 3:
		for summon in army.summons.duplicate():
			army.dismiss(summon)
		await clear_horde()
		for m in 20:
			_harvest(GROUND + ahead * (2.0 + m % 5) + ahead.cross(Vector3.UP) * (m / 5 - 1.5) * 1.3, &"cleave")
		await frames(2)
		for summon in army.summons.duplicate():
			army.dismiss(summon)
		player.souls.current = 0
		var target: int = _spawn_still(GROUND + ahead * 11.0)
		_press()
		await frames(2)
		var marching: Array = _get_marching()
		check("order %d: fourteen stand up where they died" % (n + 1), marching.size() == 14, "%d" % marching.size())
		var from: float = marching[0].position.dot(ahead)
		await frames(100)
		check("they march", marching[0].position.dot(ahead) - from > 2.0, "%.1f" % (marching[0].position.dot(ahead) - from))
		check("and strike what they meet", await _wait_for(func() -> bool: return horde.agents.healths[target] < TOUGH, 300))
		await frames(560)
		check("for eight seconds", _get_marching().is_empty())


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _reset()
		TrainingBuild.set_class(player, &"wraithcaller", tier)
		await frames(3)
		var summon: Summon = _raise(GROUND + Vector3(0.0, 0.0, -3.0))
		rule.wraiths.turn(summon, 3.0)
		var foe: Foe = _spawn_fading(GROUND + Vector3(0.0, 0.0, -4.0))
		await _wait_for(func() -> bool: return not foe.is_alive(), 160)
		var left: float = rule.wraiths._left.get(summon, 0.0)
		check("tier %d: an execution keeps it up: %s" % [tier, tier >= 3], (left > 3.0) == (tier >= 3), "%.1f" % left)
		for n in 14:
			_raise(GROUND + Vector3(n - 7.0, 0.0, 3.0))
		for other in army.summons.duplicate():
			rule.wraiths.turn(other, 10.0)
		check("tier %d: eight turn everyone: %s" % [tier, tier == 5], (_count_wraiths() == 15) == (tier == 5), "%d" % _count_wraiths())
	check("it ends as Emperor of the Unburied", player.classes.get_display_name() == "Emperor of the Unburied")
	check("it carries Last Order", player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"last_order")


## A Soul card must not starve the army.
func _test_army() -> void:
	section("The army of both schools")
	await _reset()
	TrainingBuild.set_ability(player, &"raise_dead", 3, 0, 12)
	TrainingBuild.set_ability(player, &"soul_shards", 0, 0, 3)
	await frames(300)
	var cap: int = (player.loadout.get_abilities()[1] as RaiseSummons).get_cap()
	check("everyone stands", army.count_standing() == cap and cap >= 5, "%d of %d" % [army.count_standing(), cap])
	for summon in army.summons.duplicate():
		summon.health = 0.0
	await frames(2)
	player.souls.current = 50
	await frames(900)
	check("the fallen are raised again with Souls", army.count_standing() == cap and player.souls.current < 50, "%d of %d, %d Souls" % [army.count_standing(), cap, player.souls.current])


func _get_marching() -> Array:
	return army.summons.filter(func(summon: Summon) -> bool: return summon.source == &"last_order")


# --- Help -------------------------------------------------------------------

func _wait_army() -> void:
	await _wait_for(func() -> bool: return army.player != null, 60)


## Kills a Marked enemy at `at`, as one of the player's attacks would.
func _harvest(at: Vector3, source: StringName = &"x") -> void:
	horde.spawn(0, at)
	var index: int = horde.get_count() - 1
	marks.mark(index, 9.0)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 9999.0
	hit.source = source
	horde.damage_agent(index, hit, Vector3.FORWARD)


## A Marked enemy at a tenth of its health, that stands still.
func _spawn_fading(at: Vector3) -> Foe:
	horde.spawn(0, at)
	var index: int = horde.get_count() - 1
	horde.agents.speeds[index] = 0.0
	marks.mark(index, 60.0)
	horde.agents.healths[index] = horde.agents.max_healths[index] * 0.1
	return Foe.from_swarm(horde, index)


func _count_wraiths() -> int:
	return army.summons.filter(func(summon: Summon) -> bool: return summon.is_wraith).size()


func _raise(at: Vector3, unit: ArmySim.Unit = ArmySim.Unit.WARRIOR) -> Summon:
	var summon: Summon = army.raise(unit, at)
	summon.set_state(Summon.State.STANDING)
	return summon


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


func _spawn_marked(at: Vector3) -> int:
	var index: int = _spawn_still(at)
	marks.mark(index, 60.0)
	return index


func _spawn_brute(at: Vector3) -> int:
	horde.spawn(1, at)
	var index: int = horde.get_count() - 1
	horde.agents.healths[index] = TOUGH
	horde.agents.max_healths[index] = TOUGH
	horde.agents.speeds[index] = 0.0
	return index


func _spawn_knight(at: Vector3) -> BigEnemy:
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	knight.position = at
	arena.add_child(knight)
	knight.get_node("AI").set_physics_process(false)
	await frames(2)
	return knight


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	await clear_horde()
	for summon in army.summons.duplicate():
		army.dismiss(summon)
	army.graves.clear()
	player.traits.remove(&"death_dominion")
	await frames(3)
	TrainingBuild.unlock_fusion(player, &"death_dominion")
	player.traits.add(&"death_dominion")
	give(&"long_shadow")
	player.loadout.get_abilities()[0]._cooldown_left = 10000.0
	player.souls.current = 0
	await place(GROUND)
