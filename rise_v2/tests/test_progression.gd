extends "res://tests/test_harness.gd"
## Tests experience, level-ups, cards, attributes and classes.
## Run with: tests/run_all.sh progression


func _run_tests() -> void:
	await _test_experience()
	await _test_attributes()
	await _test_cards()
	await _test_forms()
	await _test_classes()


func _test_experience() -> void:
	section("Experience")
	var experience: Experience = player.experience
	orbs.pickup_radius = 3.0
	await place(Vector3(0.0, 0.0, 3.0))
	for n in 5:
		horde.spawn(0, Vector3(20.0 + n, 0.0, 3.0))
	await frames(2)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 1000.0
	horde.damage_circle(Vector3(22.0, 0.0, 3.0), 6.0, hit)
	await frames(5)
	check("each kill drops an orb", orbs.get_count() == 5, "%d orbs" % orbs.get_count())
	check("orbs out of reach are not collected", experience.current_xp == 0)
	await place(Vector3(22.0, 0.0, 3.0))
	await frames(40)
	check("orbs fly to a nearby player", orbs.get_count() == 0 and experience.current_xp == 5,
		"%d orbs left, %d xp" % [orbs.get_count(), experience.current_xp])

	var needed: int = experience.get_needed_xp()
	experience.add(needed - experience.current_xp)
	await frames(3)
	check("filling the bar gives a level", experience.level == 2, "level %d" % experience.level)
	check("each level costs more", experience.get_needed_xp() > needed, "%d then %d" % [needed, experience.get_needed_xp()])
	check("before a class, an even level gives a free point", player.stats.free_points == 1)
	experience.add(experience.get_needed_xp() - experience.current_xp)
	await frames(3)
	check("an odd level gives none", experience.level == 3 and player.stats.free_points == 1, "%d points" % player.stats.free_points)
	check("a level gives one card", player.loadout.get_abilities().size() + player.traits.get_all().size() >= 1
		or player.skills.get_skill(SkillSlots.Slot.MOVEMENT) != null)


func _test_attributes() -> void:
	section("Attributes")
	var stats: PlayerStats = player.stats
	var speed: float = player.get_node("Walk").run_speed
	stats.grant_free_points(3)
	check("a free point can be spent", stats.spend_free_point(PlayerStats.Attribute.MIGHT))
	check("Might raises damage", is_equal_approx(player.offense.make_hit(HitInfo.Kind.BLUNT, 100.0, 0.0).damage, 102.0))
	check("Might does not raise magic", is_equal_approx(player.offense.make_hit(HitInfo.Kind.BLUNT, 100.0, 0.0, Schools.School.FIRE).damage, 100.0))
	stats.spend_free_point(PlayerStats.Attribute.AGILITY)
	stats.spend_free_point(PlayerStats.Attribute.VITALITY)
	check("Agility raises run speed", player.get_node("Walk").run_speed > speed)
	check("Agility speeds up cooldowns", stats.get_cooldown_rate() > 1.0)
	check("Vitality raises max health", is_equal_approx(health.max_health, 106.0), "%.0f" % health.max_health)
	stats.free_points = 0
	check("points cannot be spent without any", not stats.spend_free_point(PlayerStats.Attribute.MIGHT))


func _test_cards() -> void:
	section("Cards")
	var dealer: CardDealer = level_up.dealer
	var all_distinct: bool = true
	var always_owned_school: bool = true
	var never_manual: bool = true
	give(&"fireball")
	for n in 40:
		var cards: Array[ChoiceOption] = dealer.deal(3)
		var seen: Array = []
		var has_owned: bool = false
		for card in cards:
			var definition: AbilityDefinition = card.payload
			if definition in seen:
				all_distinct = false
			seen.append(definition)
			if player.loadout.get_school_cards(definition.school) > 0:
				has_owned = true
			if definition.kind == AbilityDefinition.Kind.MANUAL:
				never_manual = false
		if not has_owned or cards.size() != 3:
			always_owned_school = false
	check("a deal is three different cards", all_distinct)
	check("one card is always from a school in use", always_owned_school)
	check("class skills never appear on cards", never_manual)

	upgrade(&"fireball", 5)
	var definition: AbilityDefinition = player.ability_pool.find(&"fireball")
	var bolt: Ability = player.loadout.find(definition)
	bolt.upgrade_evenly(10 - bolt.rank)
	check("rank 10 is the end of Common", bolt.rank == 10 and bolt.is_capped(), "rank %d" % bolt.rank)
	var is_tier_up: bool = true
	for n in 10:
		var found: bool = false
		for card in dealer.deal(3):
			found = found or (card.payload == definition and card.action == ChoiceOption.Action.TIER_UP)
		is_tier_up = is_tier_up and found
	check("then one card is always its tier-up", is_tier_up)


func _test_forms() -> void:
	section("Tiers, forms, reroll and banish")
	remove_abilities()
	give(&"severing_slash")
	var slash: Ability = player.loadout.find(player.ability_pool.find(&"severing_slash"))
	slash.set_tier(AbilityTier.Tier.RARE)
	check("Rare owes a choice of two forms", slash.get_owed_options().size() == 2, "%d forms" % slash.get_owed_options().size())
	var before: float = slash.value("damage")
	slash.choose_milestone(slash.get_owed_options()[1])
	check("Heavy Edge multiplies the damage", is_equal_approx(slash.value("damage"), before * 1.6), "%.1f" % slash.value("damage"))
	check("a form is chosen once", slash.get_owed_options().is_empty())
	check("a higher tier allows more ranks", slash.get_max_rank() == 20)

	var dealer: CardDealer = level_up.dealer
	var cleave: AbilityDefinition = player.ability_pool.find(&"cleave")
	dealer.banish(cleave)
	var was_dealt: bool = false
	for n in 60:
		for card in dealer.deal(3):
			if card.payload == cleave:
				was_dealt = true
	check("a banished card is never dealt again", not was_dealt)
	dealer.set_banished([])


func _test_classes() -> void:
	section("The class ladder")
	var classes: PlayerClasses = player.classes
	var catalog: ClassCatalog = classes.catalog
	check("a run starts with no class", classes.current == null and classes.get_display_name() == "Core-Touched")
	level_up.picker = func(_options: Array[ChoiceOption]) -> int: return 0
	await _reach_level(9)
	check("no class is offered before level 10", classes.current == null)

	remove_abilities()
	for id: StringName in [&"fireball", &"flame_nova", &"blood_lance", &"leech_swarm", &"ice_shards"]:
		give(id)
	player.experience.level = 10
	check("a mixed build is still offered six Common classes", classes.get_offers().size() == 6, "%d offers" % classes.get_offers().size())
	player.loadout.set_all_school_cards({Schools.School.FIRE: 6, Schools.School.BLOOD: 3, Schools.School.FROST: 1})
	var offers: Array[ClassOffer] = classes.get_offers()
	check("six Fire cards add both Fire classes", offers.size() == 8 and _find(offers, &"pyromancer") != null and _find(offers, &"ashwalker") != null, "%d offers" % offers.size())

	var intelligence: int = player.stats.get_points(PlayerStats.Attribute.INTELLIGENCE)
	level_up.picker = _pick_class.bind(&"pyromancer")
	await level_up._run_one_level()
	check("Pyromancer is Uncommon", classes.current == catalog.find(&"pyromancer") and classes.tier == 1, classes.get_title())
	check("it gives points at once", player.stats.get_points(PlayerStats.Attribute.INTELLIGENCE) >= intelligence + 5)
	check("it turns a basic into Inferno", player.loadout.find(player.ability_pool.find(&"inferno")) != null)
	check("it gives two passives", player.passives.get_held().size() == 2, "%d" % player.passives.get_held().size())

	player.loadout.set_all_school_cards({Schools.School.FIRE: 11, Schools.School.BLOOD: 9, Schools.School.FROST: 3})
	player.experience.level = 25
	level_up.picker = _pick_class.bind(&"steamcaller")
	await level_up._run_one_level()
	check("level 25 offers Rare classes of two schools", classes.current == catalog.find(&"steamcaller") and classes.tier == 2, classes.get_title())
	check("the class brings its Fusion", player.fusions.has(&"thermal_shock") and player.traits.has(&"thermal_shock"))
	var nova: Ability = player.loadout.find(player.ability_pool.find(&"flame_nova"))
	var row: Ability = player.loadout.find(player.ability_pool.find(&"glacier_breaker"))
	check("it remakes an ability of each school", nova != null and nova.new_name == "Whiteout" and row != null and row.new_name == "Boiling Fissure")
	check("its own abilities rise to its tier", nova.tier == 2 and row.tier == 2)
	check("Rare holds three passives", player.passives.get_held().size() == 3)

	var slots: int = player.loadout.get_abilities().size()
	player.experience.level = 50
	await level_up._run_one_level()
	var merged: Ability = player.loadout.find(player.ability_pool.find(&"geyser"))
	check("at Epic its two abilities can merge", merged != null and merged.tier == 3 and player.loadout.merge_count == 1)
	check("what was merged away is not dealt again", not level_up.dealer._can_offer(player.ability_pool.find(&"flame_nova")))
	var before: Array = player.loadout.get_abilities().map(func(ability: Ability) -> StringName: return ability.definition.id)
	ClassPowers.remake(player)
	var after: Array = player.loadout.get_abilities().map(func(ability: Ability) -> StringName: return ability.definition.id)
	check("a later evolution leaves the other abilities alone", before == after)
	check("a merge frees a slot, which a card may fill", player.loadout.get_abilities().size() <= slots)

	var saved: Dictionary = PlayerSnapshot.save(player)
	check("the climb carries passives, merges and Fusions", saved["passives"].size() == 3 and saved["merges"] == 1 and saved["evolutions"] == 3 and &"thermal_shock" in saved["fusions"])


func _find(offers: Array[ClassOffer], id: StringName) -> ClassOffer:
	for offer in offers:
		if offer.definition.id == id:
			return offer
	return null


## Takes the class called `wanted` when it is offered, or else the first option.
func _pick_class(options: Array[ChoiceOption], wanted: StringName) -> int:
	for index in options.size():
		var offer: ClassOffer = options[index].payload as ClassOffer
		if offer != null and offer.definition.id == wanted:
			return index
	return 0


func _reach_level(level: int) -> void:
	while player.experience.level < level:
		player.experience.add(player.experience.get_needed_xp() - player.experience.current_xp)
		await frames(2)
