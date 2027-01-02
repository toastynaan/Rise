extends "res://tests/test_harness.gd"
## Tests the status effects and the automatic abilities of the six newer
## schools: Fire, Frost, Lightning, Void, Soul and Ki. The class
## skills and the passives are in test_class_skills.gd.
## Run with: tests/run_all.sh schools

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const FAR_AWAY: Vector3 = Vector3(9.0, 0.0, 3.0)
## Every automatic ability of the six schools.
const ABILITIES: Array[StringName] = [
	&"fireball", &"fire_ring", &"burning_ground", &"water_bolt", &"water_pulse", &"water_wave",
	&"lightning_strike", &"chain_lightning", &"thunder_wave", &"lightning_spear", &"void_orb", &"spatial_collapse",
	&"rift_prison", &"soul_drain", &"soul_shards", &"soul_devour", &"lightning_area", &"null_field",
	&"spirit_spiral", &"flurry", &"palm_strike", &"spirit_fists"]


func _run_tests() -> void:
	await _test_statuses()
	await _test_reactions()
	await _test_abilities()
	await _test_cards()


func _test_statuses() -> void:
	section("Status effects")
	await _reset()
	var burning: int = spawn_tough(FAR_AWAY)
	horde.status.apply(burning, Status.Kind.BURNING, 2.0, 10.0)
	await frames(150)
	var lost: float = TOUGH - horde.get_agent_health(burning)
	check("Burning deals its damage over its time, then stops", lost > 15.0 and lost < 25.0, "lost %.1f of 20" % lost)

	await _reset()
	var walker: int = spawn_tough(Vector3(-12.0, 0.0, 3.0))
	var chilled: int = spawn_tough(Vector3(12.0, 0.0, 3.0))
	var frozen: int = spawn_tough(Vector3(0.0, 0.0, 15.0))
	horde.status.apply(chilled, Status.Kind.CHILLED, 5.0, 0.5)
	horde.status.apply(frozen, Status.Kind.FROZEN, 5.0, 0.0)
	await frames(60)
	var walked: float = 12.0 - absf(horde.get_agent_position(walker).x)
	var crawled: float = 12.0 - absf(horde.get_agent_position(chilled).x)
	check("a Chilled enemy walks about half as fast", crawled > walked * 0.35 and crawled < walked * 0.65, "%.1f m against %.1f m" % [crawled, walked])
	check("a Frozen enemy does not move", absf(horde.get_agent_position(frozen).z - 15.0) < 0.1)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 100.0
	horde.damage_agent(frozen, hit, Vector3.ZERO)
	horde.damage_agent(walker, hit, Vector3.ZERO)
	check("a Frozen enemy takes half again as much damage", is_equal_approx(TOUGH - horde.get_agent_health(frozen), 150.0) and is_equal_approx(TOUGH - horde.get_agent_health(walker), 100.0))
	horde.status.apply(walker, Status.Kind.CORRUPTED, 5.0, 0.2)
	horde.damage_agent(walker, hit, Vector3.ZERO)
	check("a Corrupted enemy takes more damage", is_equal_approx(TOUGH - horde.get_agent_health(walker), 220.0), "lost %.0f" % (TOUGH - horde.get_agent_health(walker)))

	horde.spawn(1, Vector3(4.0, 0.0, 12.0))
	var brute: int = horde.get_count() - 1
	horde.status.apply(brute, Status.Kind.FROZEN, 5.0, 0.0)
	check("a heavy enemy turns Brittle, not Frozen", horde.status.ice.is_brittle(brute) and not horde.status.has(brute, Status.Kind.FROZEN))


func _test_reactions() -> void:
	section("Status reactions")
	await _reset()
	var first: int = spawn_tough(FAR_AWAY)
	var second: int = spawn_tough(FAR_AWAY + Vector3(1.5, 0.0, 0.0))
	# Arcs are closed until something opens them.
	player.traits.add(&"last_spark")
	await frames(1)
	horde.status.apply(first, Status.Kind.SHOCKED, 5.0, 30.0)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 1.0
	horde.damage_agent(first, hit, Vector3.ZERO)
	await frames(3)
	check("a hit on a Shocked enemy arcs to the next one", is_equal_approx(TOUGH - horde.get_agent_health(second), 30.0), "lost %.0f" % (TOUGH - horde.get_agent_health(second)))
	check("the shock moves along with the arc", horde.status.has(second, Status.Kind.SHOCKED) and not horde.status.has(first, Status.Kind.SHOCKED))
	player.traits.remove(&"last_spark")

	await _reset()
	first = spawn_tough(FAR_AWAY)
	second = spawn_tough(FAR_AWAY + Vector3(1.5, 0.0, 0.0))
	horde.status.apply(first, Status.Kind.FROZEN, 5.0, 0.0)
	var fire: HitInfo = HitInfo.new()
	fire.damage = 10.0
	fire.status = Status.Kind.BURNING
	fire.status_time = 3.0
	fire.status_power = 1.0
	horde.damage_agent(first, fire, Vector3.ZERO)
	await frames(3)
	check("without Thermal Shock an enemy can be Burning and Frozen at once", horde.status.has(first, Status.Kind.FROZEN) and horde.status.has(first, Status.Kind.BURNING))
	check("and nothing bursts", is_equal_approx(horde.get_agent_health(second), TOUGH))

	await _reset()
	horde.spawn(0, FAR_AWAY)
	second = spawn_tough(FAR_AWAY + Vector3(1.2, 0.0, 0.0))
	horde.status.apply(0, Status.Kind.BURNING, 5.0, 100.0)
	await frames(40)
	check("fire jumps from a burning body to its neighbour", horde.get_count() == 1 and horde.status.has(0, Status.Kind.BURNING), "%d alive" % horde.get_count())

	await _reset()
	give(&"soul_drain")
	silence_abilities()
	horde.spawn(0, FAR_AWAY)
	horde.status.apply(0, Status.Kind.MARKED, 5.0, 0.5)
	var souls_before: int = player.souls.current
	hit.damage = 50.0
	horde.damage_agent(0, hit, Vector3.ZERO)
	await frames(2)
	check("a Marked enemy gives a Soul when it dies", player.souls.current == souls_before + 1, "%d -> %d" % [souls_before, player.souls.current])


## Every ability, in each of its two forms, deals damage with no script
## error. Then a few of their own rules.
func _test_abilities() -> void:
	section("Abilities of the six schools")
	for id in ABILITIES:
		for form in 2:
			await _reset()
			remove_abilities()
			spawn_ring(10, player.global_position, 2.4)
			spawn_ring(10, player.global_position, 5.0)
			for index in horde.get_count():
				horde.agents.healths[index] = TOUGH
				horde.agents.max_healths[index] = TOUGH
				# Soul Devour needs Marked enemies.
				horde.status.apply(index, Status.Kind.MARKED, 20.0, 0.1)
			var definition: AbilityDefinition = player.ability_pool.find(id)
			var ability: Ability = player.loadout.add(definition)
			ability.upgrade_evenly(6)
			ability.set_tier(AbilityTier.Tier.RARE)
			ability.choose_milestone(ability.get_owed_options()[form])
			var before: float = player.damage_log.get_amount(id)
			await frames(200)
			var dealt: float = player.damage_log.get_amount(id) - before
			check("%s (%s) deals damage" % [definition.display_name, definition.get_options(AbilityTier.Tier.RARE, [])[form].title], dealt > 0.0, "%.0f" % dealt)

	await _reset()
	remove_abilities()
	spawn_ring(8, player.global_position, 2.2)
	for index in horde.get_count():
		horde.agents.healths[index] = TOUGH
	TrainingBuild.set_ability(player, &"water_pulse", AbilityTier.Tier.RARE, 0)
	await frames(45)
	var frozen: int = 0
	for index in horde.get_count():
		if horde.status.has(index, Status.Kind.FROZEN):
			frozen += 1
	check("Frost Nova freezes the enemies around the player", frozen >= 7, "%d of 8 frozen" % frozen)

	await _reset()
	remove_abilities()
	for n in 6:
		spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -4.0 - 2.0 * n))
	give(&"chain_lightning")
	await frames(45)
	var struck: int = 0
	for index in horde.get_count():
		if horde.get_agent_health(index) < TOUGH:
			struck += 1
	check("a new Chain Lightning strikes one enemy and does not jump", struck == 1, "%d struck" % struck)

	await _reset()
	remove_abilities()
	horde.spawn(0, OPEN_GROUND + Vector3(3.0, 0.0, 0.0))
	horde.agents.max_healths[0] = 100.0
	horde.agents.healths[0] = 20.0
	horde.status.apply(0, Status.Kind.MARKED, 20.0, 0.1)
	give(&"soul_devour")
	await frames(45)
	check("Soul Devour kills a Marked enemy that is low on health", horde.get_count() == 0, "%d alive" % horde.get_count())


func _test_cards() -> void:
	section("Cards with nine schools")
	level_up.dealer.open_schools = []
	await _reset()
	remove_abilities()
	var schools: Dictionary = {}
	for n in 40:
		for option in level_up.dealer.deal_first_abilities(3):
			schools[(option.payload as AbilityDefinition).school] = true
	check("the core's first offer reaches every school", schools.size() == Schools.NAMES.size(), "%d of %d schools" % [schools.size(), Schools.NAMES.size()])
	give(&"fireball")
	give(&"water_bolt")
	give(&"lightning_strike")
	var strays: int = 0
	for n in 60:
		for option in level_up.dealer.deal(3):
			var school: int = (option.payload as AbilityDefinition).school
			if school != Schools.School.FIRE and school != Schools.School.FROST and school != Schools.School.LIGHTNING:
				strays += 1
	check("with three schools held, no card comes from a fourth", strays == 0, "%d cards from other schools" % strays)
	await _test_one_school()


## The switch for testing one school. See CardDealer.only_school.
func _test_one_school() -> void:
	await _reset()
	remove_abilities()
	CardDealer.only_school = Schools.School.FIRE
	var first: Dictionary = {}
	var later: Dictionary = {}
	var strays: int = 0
	var fewest: int = 3
	for n in 40:
		var options: Array[ChoiceOption] = level_up.dealer.deal_first_abilities(3)
		fewest = mini(fewest, options.size())
		for option in options:
			first[(option.payload as AbilityDefinition).id] = true
	give(&"fireball")
	for n in 60:
		for option in level_up.dealer.deal(3) + level_up.dealer.deal_new_schools(3) + level_up.dealer.deal_treasure(3):
			var definition: AbilityDefinition = option.payload as AbilityDefinition
			later[definition.id] = true
			if definition.school != Schools.School.FIRE or definition.fusion != &"":
				strays += 1
	CardDealer.only_school = -1
	check("with only Fire switched on, the first offer has three Fire moves", fewest == 3 and first.has(&"flame_wave") and first.has(&"flame_trail"), str(first.keys()))
	check("and every later card and altar is Fire too", strays == 0 and later.size() >= 5, "%d others, %s" % [strays, later.keys()])


func _reset() -> void:
	await clear_horde()
	await place(OPEN_GROUND)
