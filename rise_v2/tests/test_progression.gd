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
	give(&"severing_slash")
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

	upgrade(&"severing_slash", 5)
	var definition: AbilityDefinition = player.ability_pool.find(&"severing_slash")
	var slash: Ability = player.loadout.find(definition)
	slash.upgrade_evenly(10 - slash.rank)
	check("rank 10 is the end of Common", slash.rank == 10 and slash.is_capped(), "rank %d" % slash.rank)
	var is_tier_up: bool = true
	for n in 10:
		var found: bool = false
		for card in dealer.deal(3):
			found = found or (card.payload == definition and card.action == ChoiceOption.Action.TIER_UP)
		is_tier_up = is_tier_up and found
	check("then one card is always its tier-up", is_tier_up)


func _test_forms() -> void:
	section("Tiers, forms, reroll and banish")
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
	section("Classes and Fusions")
	var classes: PlayerClasses = player.classes
	var catalog: ClassCatalog = classes.catalog
	check("a run starts with no class", classes.current == null and classes.get_display_name() == "Core-Touched")
	await _reach_level(9)
	check("no class is offered before level 10", classes.current == null)
	player.loadout.set_all_school_cards({Schools.School.BLADE: 5})
	await _reach_level(10)
	check("level 10 and five Blade cards make a Blade class", classes.starter == catalog.find(&"severer") and classes.tier == 0, classes.get_title())
	check("the class brings its two skills",
		player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"judgement_cut"
		and player.skills.get_skill(SkillSlots.Slot.MOVEMENT).definition.id == &"flash_step")
	check("the class brings its first passive", player.traits.has(&"clean_cut") and not player.traits.has(&"weak_seams"))
	var might: int = player.stats.get_points(PlayerStats.Attribute.MIGHT)
	await _reach_level(11)
	check("the class adds attribute points each level", player.stats.get_points(PlayerStats.Attribute.MIGHT) == might + 1)

	player.loadout.set_all_school_cards({Schools.School.BLADE: 8, Schools.School.FORCE: 8})
	check("eight cards in two schools unlock their Fusion", player.fusions.has(&"sword_dominion") and player.traits.has(&"sword_dominion"))
	level_up.picker = func(options: Array[ChoiceOption]) -> int: return options.size() - 1
	await _reach_level(25)
	check("level 25 offers the Fusion class", classes.current == catalog.find(&"sword_emperor") and classes.tier == 1, classes.get_title())
	check("the starter's line goes on", player.traits.has(&"clean_cut") and player.traits.has(&"weak_seams"))


func _reach_level(level: int) -> void:
	while player.experience.level < level:
		player.experience.add(player.experience.get_needed_xp() - player.experience.current_xp)
		await frames(2)
