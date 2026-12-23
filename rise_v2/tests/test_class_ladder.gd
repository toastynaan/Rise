extends "res://tests/test_harness.gd"
## Tests what the class ladder brings: the Common passives and their
## upgrades, the Common skills, Hell Lance, the merged abilities and Ruin.
## The offers and the order of an evolution are in test_progression.gd.
## Run with: tests/run_all.sh class_ladder

const _SPOT: Vector3 = Vector3(0.0, 0.0, 3.0)
const _SKILLS: Array[StringName] = [&"great_cleave", &"arcane_burst", &"fan_of_knives", &"shield_slam", &"whirlwind", &"call_the_fallen"]
const _MERGED: Array[StringName] = [&"conflagration", &"crimson_eclipse", &"white_grave", &"blood_sun", &"geyser", &"crimson_glacier"]


func _run_tests() -> void:
	health.max_health = 100000.0
	await _test_hit_passives()
	await _test_body_passives()
	await _test_summons()
	_test_upgrades()
	await _test_skills()
	await _test_hell_lance()
	await _test_merged()
	await _test_ruin()


func _test_hit_passives() -> void:
	section("Common passives that change hits")
	await _start()
	var near: int = _dummy(_SPOT + Vector3(2.0, 0.0, 0.0))
	var far: int = _dummy(_SPOT + Vector3(9.0, 0.0, 0.0))
	await _hold(&"front_line")
	check("Front Line: 20% more up close", _is_near(_strike(near), 12.0) and _is_near(_strike(far), 10.0))
	await _hold(PlayerPassives.UPGRADES.get_trait(&"front_line"))
	check("upgraded: 40%", _is_near(_strike(near), 14.0))
	await _start()
	var fresh: int = _dummy(_SPOT + Vector3(2.0, 0.0, 0.0))
	await _hold(&"first_cut")
	check("First Cut: double on an unhurt enemy, once", _is_near(_strike(fresh), 20.0) and _is_near(_strike(fresh), 10.0))
	await _start()
	await _hold(&"double_cast")
	var casts: int = 0
	for n in 16:
		if player.offense.claim_double_cast():
			casts += 1
	check("Double Cast: every eighth ability", casts == 2, "%d of 16" % casts)
	await _hold(&"lingering")
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, 1.0, 0.0, Schools.School.FIRE)
	player.offense.add_status(hit, Status.Kind.BURNING, 4.0, 1.0)
	check("Lingering: states last 25% longer", _is_near(hit.status_time, 5.0 * player.stats.get_duration_multiplier()))


func _test_body_passives() -> void:
	section("Common passives of the body")
	await _start()
	await _hold(&"brace")
	var first: float = _hurt(100.0)
	var second: float = _hurt(100.0)
	check("Brace: one blow is halved", _is_near(first, second * 0.5), "%.0f then %.0f" % [first, second])
	await _start()
	await _hold(&"hold_ground")
	for n in 14:
		_dummy(_SPOT + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 14.0) * 3.0)
	await frames(30)
	check("Hold Ground: 15% less in a crowd", _is_near(_hurt(100.0), second * 0.85))
	await _start()
	await _hold(&"rage")
	await _hold(&"bloodied")
	health.spend(health.max_health * 0.75)
	await frames(3)
	check("Rage: faster when hurt", player.stats.get_cooldown_rate() > 1.25, "%.2f" % player.stats.get_cooldown_rate())
	check("Bloodied: 25% more damage when hurt", _is_near(player.offense.damage_scale, 1.25))
	await _hold(&"second_wind")
	var before: float = health.get_current_health()
	await _kill_crowd(30)
	await frames(3)
	check("Second Wind: 25 kills heal", health.get_current_health() > before + health.max_health * 0.05)


func _test_summons() -> void:
	section("Common passives that raise the dead")
	await _start()
	var army: ArmySim = ArmySim.find(player)
	await _hold(&"pack_leader")
	await frames(10)
	check("Pack Leader: one skeleton follows", army.get_count() == 1, "%d" % army.get_count())
	await _hold(&"grave_call")
	await _kill_crowd(45)
	await frames(5)
	check("Grave Call: 40 kills raise one", army.get_count() == 2, "%d" % army.get_count())


func _test_upgrades() -> void:
	section("Passive upgrades")
	var missing: PackedStringArray = PackedStringArray()
	for definition in player.classes.catalog.classes:
		var is_built: bool = definition.schools.is_empty() or definition.schools == [Schools.School.FIRE] or definition.schools == [Schools.School.BLOOD] or definition.schools == [Schools.School.FROST]
		if not is_built:
			continue
		for passive in PassivePool.get_passives(definition, player.classes.catalog, player.ability_pool):
			if PlayerPassives.UPGRADES.find(passive.id) == null:
				missing.append(passive.title)
	check("every passive of this build has an upgrade", missing.is_empty(), ", ".join(missing))


func _test_skills() -> void:
	section("Common skills")
	for id in _SKILLS:
		await _start()
		var ahead: Vector3 = SkillAim.get_flat_direction(player)
		for n in 24:
			_dummy(player.global_position + ahead.rotated(Vector3.UP, (n % 6 - 2.5) * 0.25) * (1.6 + 0.9 * (n / 6)))
			_dummy(SkillAim.get_ground_point(player, 12.0) + Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-2.0, 2.0)))
		player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(id))
		await frames(4)
		player.skills.press(SkillSlots.Slot.PRIMARY)
		await frames(140)
		var dealt: float = player.damage_log.get_amount(id)
		check("%s deals damage" % id, dealt > 30.0, "%.0f" % dealt)


func _test_hell_lance() -> void:
	section("Hell Lance")
	await _start()
	TrainingBuild.unlock_fusion(player, &"hellfire")
	var lance: Ability = player.loadout.add(player.ability_pool.find(&"blood_lance"))
	lance.choose_milestone(lance.definition.find_milestone(&"hell_lance"))
	for n in 6:
		_dummy(_SPOT + Vector3(3.0 + n, 0.0, 0.0))
	health.spend(health.max_health * 0.5)
	var before: float = health.get_current_health()
	await frames(150)
	var cursed: int = 0
	for index in horde.agents.count:
		if horde.agents.wounds[index] > 0 and horde.status.has(index, Status.Kind.BURNING):
			cursed += 1
	check("it leaves enemies burning and bleeding", cursed >= 2, "%d" % cursed)
	check("their fire heals the player", health.get_current_health() > before, "+%.0f" % (health.get_current_health() - before))


func _test_merged() -> void:
	section("Merged abilities")
	for id in _MERGED:
		await _start()
		var definition: AbilityDefinition = player.ability_pool.find(id)
		if definition.fusion != &"":
			TrainingBuild.unlock_fusion(player, definition.fusion)
		for n in 40:
			var index: int = _dummy(_SPOT + Vector3.FORWARD.rotated(Vector3.UP, n * 0.7) * (2.0 + n * 0.12))
			horde.wounds.open(index, 3, 10.0)
		var ability: Ability = player.loadout.add(definition, AbilityTier.Tier.EPIC)
		check("%s has room for 50 ranks" % id, _count_steps(definition) >= 49, "%d" % _count_steps(definition))
		await frames(480)
		var dealt: float = player.damage_log.get_amount(id)
		check("%s deals damage" % id, dealt > 300.0, "%.0f" % dealt)
		ability.upgrade_evenly(39)
		await frames(10)
		check("%s keeps a cooldown above zero" % id, ability.value("cooldown") > 0.5, "%.1f s" % ability.value("cooldown"))


func _test_ruin() -> void:
	section("Herald of Ruin")
	await _start()
	TrainingBuild.set_class(player, &"herald_of_ruin", AbilityTier.Tier.MYTHIC)
	await frames(5)
	check("it holds three Fusions", player.fusions.has(&"hellfire") and player.fusions.has(&"thermal_shock") and player.fusions.has(&"red_ice"))
	var index: int = _dummy(_SPOT + Vector3(6.0, 0.0, 0.0))
	_dummy(_SPOT + Vector3(7.0, 0.0, 0.0))
	horde.status.burn.ignite(index, 5.0, 1.0, &"test")
	horde.wounds.open(index, 3, 5.0)
	horde.status.ice.chill(index, 5.0, 0.3)
	var kill: HitInfo = HitInfo.new()
	kill.damage = 1000000.0
	horde.damage_agent(index, kill, Vector3.RIGHT)
	await frames(5)
	check("Ruin goes off", player.damage_log.get_amount(&"ruin") > 0.0)


## An empty floor and a player without a class, abilities or passives.
func _start() -> void:
	TrainingBuild.clear_class(player)
	remove_abilities()
	for trait_name: StringName in player.traits.get_all().duplicate():
		player.traits.remove(trait_name)
	clear_horde()
	ArmySim.find(player).summons.clear()
	player.damage_log.set_totals({})
	health.heal(health.max_health)
	await place(_SPOT)
	await frames(6)


func _hold(trait_name: StringName) -> void:
	player.traits.add(trait_name)
	await frames(4)


## A tough enemy that stands still.
func _dummy(place: Vector3) -> int:
	var index: int = spawn_tough(place)
	horde.agents.speeds[index] = 0.0
	return index


## Hits one enemy for 10 and returns what it lost.
func _strike(index: int) -> float:
	var hit: HitInfo = HitInfo.new()
	hit.damage = 10.0
	var before: float = horde.agents.healths[index]
	horde.damage_agent(index, hit, Vector3.RIGHT)
	return before - horde.agents.healths[index]


func _hurt(amount: float) -> float:
	health.invulnerable = false
	health.evade_chance = 0.0
	health.grace_after_hit = 0.0
	var before: float = health.get_current_health()
	health.take_damage(amount)
	return before - health.get_current_health()


func _kill_crowd(count: int) -> void:
	var hit: HitInfo = HitInfo.new()
	hit.damage = 1000000.0
	for n in count:
		_dummy(_SPOT + Vector3(8.0, 0.0, 0.0) + Vector3.FORWARD.rotated(Vector3.UP, n) * (1.0 + n * 0.05))
	await frames(3)
	horde.damage_circle(_SPOT + Vector3(8.0, 0.0, 0.0), 6.0, hit)


func _count_steps(definition: AbilityDefinition) -> int:
	var total: int = 0
	for step in definition.upgrades:
		total += step.max_steps
	return total


func _is_near(value: float, wanted: float) -> bool:
	return absf(value - wanted) <= absf(wanted) * 0.02 + 0.01
