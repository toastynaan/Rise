extends "res://tests/test_harness.gd"
## Tests the Water moves: how each begins, every tier and form, what water does to a
## body and what ice does. The Frost rules, skills and classes are in test_frost.gd.
## Run with: tests/run_all.sh water          everything
##           tests/run_all.sh water:base     only how the moves begin
##           tests/run_all.sh water:tiers    only every tier and form
##           tests/run_all.sh water:tiers_water_orb    the same for one move

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const MOVES: Array[StringName] = [&"water_splash", &"water_bolt", &"water_whip", &"water_wave", &"water_pulse", &"water_orb", &"water_spout"]
## The ones that turn to ice.
const ICE_FORMS: Dictionary = {
	&"water_splash": &"frost_breath", &"water_bolt": &"ice_shard", &"water_wave": &"glacier_breaker",
	&"water_pulse": &"frost_nova", &"water_orb": &"frozen_orb", &"water_spout": &"ice_spike"}
const WEAK: float = 1.0

var ice: IceRules
var _deaths: Array[DeathInfo] = []


func _run_tests() -> void:
	ice = IceRules.find(self)
	horde.agent_killed.connect(func(death: DeathInfo) -> void: _deaths.append(death))
	if wants("base"):
		await _test_one_enemy()
		await _test_areas()
		await _test_pushes()
		await _test_bodies()
		await _test_ice()
		await _test_dark_whip()
	if wants("tiers") or not wants("base"):
		await _test_tiers()


## A shot and a lash start with one enemy.
func _test_one_enemy() -> void:
	section("One enemy to begin with")
	for id: StringName in [&"water_bolt", &"water_whip"]:
		await _reset()
		for n in 3:
			spawn_tough(OPEN_GROUND + Vector3(n * 0.6, 0.0, -3.0 - n * 0.5))
		horde.agents.speeds.fill(0.0)
		await _use_once(id, 0, 0, 60)
		check("%s hits one" % id, _count_hurt() == 1, "%d hurt" % _count_hurt())


func _test_areas() -> void:
	section("Everyone in it")
	for id: StringName in [&"water_splash", &"water_wave", &"water_pulse", &"water_orb", &"water_spout"]:
		await _reset()
		for n in 4:
			spawn_tough(OPEN_GROUND + Vector3((n - 1.5) * 0.45, 0.0, -2.2))
		var far: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, 9.0))
		horde.agents.speeds.fill(0.0)
		await _use_once(id, 0, 0, 90)
		check("%s hits a group, and nobody behind the player" % id, _count_hurt() >= 3 and horde.get_agent_health(far) >= TOUGH, "%d hurt" % _count_hurt())


func _test_pushes() -> void:
	section("Water moves bodies")
	for id: StringName in [&"water_splash", &"water_wave", &"water_pulse"]:
		await _reset()
		var near: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -1.8))
		horde.agents.speeds.fill(0.0)
		await _use_once(id, 0, 0, 100)
		var away: float = horde.get_agent_position(near).distance_to(OPEN_GROUND) - 1.8
		check("%s pushes back" % id, away > 0.8, "%.1f m" % away)
	await _reset()
	var thrown: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
	horde.agents.speeds.fill(0.0)
	var ability: Ability = _use(&"water_spout", 0, 0)
	var highest: float = 0.0
	for n in 80:
		await frames(1)
		highest = maxf(highest, horde.get_agent_position(thrown).y)
		if highest > 0.0:
			ability.set("_cooldown_left", 99.0)
	check("water_spout throws up", highest > 1.5, "%.1f m" % highest)


## Water keeps whom it kills in one piece. Ice does not.
func _test_bodies() -> void:
	section("Ragdolls and limbs")
	for id in MOVES:
		await _kill_with(id, 0, 0)
		check("%s kills, and the body stays whole" % id, not _deaths.is_empty() and _deaths.all(func(death: DeathInfo) -> bool: return death.overkill <= 0.0 and not death.iced and not death.shatters), "%d dead" % _deaths.size())
	for id: StringName in ICE_FORMS:
		# Of those who were only Chilled about half break.
		var has_broken: bool = false
		for n in 8:
			await _kill_with(id, AbilityTier.Tier.RARE, 0)
			has_broken = _deaths.any(func(death: DeathInfo) -> bool: return death.iced or death.shatters)
			if has_broken:
				break
		check("%s as ice breaks them" % id, has_broken)
	await _kill_with(&"water_whip", AbilityTier.Tier.RARE, 0)
	check("dark water keeps them whole too", not _deaths.is_empty() and _deaths.all(func(death: DeathInfo) -> bool: return not death.iced and not death.shatters))


func _test_ice() -> void:
	section("Ice")
	for id: StringName in ICE_FORMS:
		var definition: AbilityDefinition = player.ability_pool.find(id)
		check("%s can turn to ice" % id, definition.get_options(AbilityTier.Tier.RARE, [])[0].id == ICE_FORMS[id])
		await _reset()
		for n in 4:
			horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3((n - 1.5) * 0.4, 0.0, -2.2)), 9.0)
		_use(id, AbilityTier.Tier.RARE, 0)
		var is_cold: bool = false
		for n in 200:
			await frames(1)
			is_cold = ice.count_frozen() > 0 or (id == &"water_bolt" and (ice.is_chilled(0) or ice.is_chilled(1) or ice.is_chilled(2)))
			if is_cold:
				break
		check("and then it is cold", is_cold)


func _test_dark_whip() -> void:
	section("Dark Water")
	await _reset()
	spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -3.0))
	horde.agents.speeds.fill(0.0)
	await _use_once(&"water_whip", 2, 1, 50)
	check("Riptide does not freeze", ice.count_frozen() == 0 and _count_hurt() == 1)
	await _reset()
	spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -3.0))
	horde.agents.speeds.fill(0.0)
	await _use_once(&"water_whip", 2, 0, 40)
	check("Dark Water does", ice.count_frozen() == 1)


## Every move at every tier and both forms hurts something.
func _test_tiers() -> void:
	section("Every tier and form")
	for id in MOVES:
		var definition: AbilityDefinition = player.ability_pool.find(id)
		var top: int = AbilityTier.Tier.LEGENDARY
		if definition.milestones.any(func(form: AbilityMilestone) -> bool: return form.tier == AbilityTier.Tier.MYTHIC):
			top = AbilityTier.Tier.MYTHIC
		check("%s has the ranks its top tier allows" % id, definition.get_total_ranks() >= AbilityTier.MAX_RANK[top], "%d ranks" % definition.get_total_ranks())
		if not wants("tiers") and not wants("tiers_%s" % id):
			continue
		for tier in top + 1:
			for form in 2:
				if form == 1 and tier < AbilityTier.Tier.RARE:
					continue
				await _reset()
				for n in 10:
					spawn_tough(OPEN_GROUND + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 10.0) * 2.4)
				for n in 10:
					spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -7.0) + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 10.0) * (1.0 + n % 2))
				var before: float = player.damage_log.get_amount(id)
				var ability: Ability = TrainingBuild.set_ability(player, id, tier, form, 0)
				# The next one is what every so many casts bring.
				for counter: String in ["_volleys", "_casts"]:
					if counter in ability:
						ability.set(counter, 59)
				ability.set("_cooldown_left", 0.03)
				await frames(150)
				var dealt: float = player.damage_log.get_amount(id) - before
				check("%s, tier %d, form %d" % [id, tier, form], dealt > 0.0, "%.0f damage" % dealt)


func _kill_with(id: StringName, tier: int, form: int) -> void:
	await _reset()
	for n in 4:
		spawn_tough(OPEN_GROUND + Vector3((n - 1.5) * 0.45, 0.0, -2.2))
	horde.agents.speeds.fill(0.0)
	horde.agents.healths.fill(WEAK)
	_deaths.clear()
	_use(id, tier, form)
	for n in 140:
		await frames(1)
		if _deaths.size() >= 1 and n > 60:
			break


func _use(id: StringName, tier: int, form: int) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, tier, form, 1)
	ability.set("_cooldown_left", 0.05)
	return ability


## It goes off one time, and the test waits for what it does.
func _use_once(id: StringName, tier: int, form: int, ticks: int) -> void:
	var ability: Ability = _use(id, tier, form)
	for n in 20:
		await frames(1)
		if float(ability.get("_cooldown_left")) > 0.2:
			break
	ability.set("_cooldown_left", 99.0)
	await frames(ticks)


func _count_hurt() -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(horde.get_agent_health(index) < TOUGH)
	return count


func _reset() -> void:
	remove_abilities()
	await clear_horde()
	for shard in FrostShards.find(self).get_all():
		shard.range_left = 0.0
		shard.sticks = false
	await place(OPEN_GROUND)
	await frames(30)
