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
	check("an even level gives a free point", player.stats.free_points == 1)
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
	check("Might raises damage", is_equal_approx(player.offense.make_hit(HitInfo.Kind.BLUNT, 100.0, 0.0).damage, 100.0 + 100.0 * stats.damage_per_might))
	stats.spend_free_point(PlayerStats.Attribute.AGILITY)
	stats.spend_free_point(PlayerStats.Attribute.VITALITY)
	check("Agility raises run speed", player.get_node("Walk").run_speed > speed)
	check("Agility speeds up cooldowns", stats.get_cooldown_rate() > 1.0)
	check("Vitality raises max health", is_equal_approx(health.max_health, 108.0), "%.0f" % health.max_health)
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
	var maxed: AbilityDefinition = player.ability_pool.find(&"severing_slash")
	var offered_again: bool = false
	for n in 30:
		for card in dealer.deal(3):
			if card.payload == maxed:
				offered_again = true
	check("a card that raises an ability is offered", offered_again)
	player.loadout.find(maxed).upgrade_evenly(100)
	offered_again = false
	for n in 30:
		for card in dealer.deal(3):
			if card.payload == maxed:
				offered_again = true
	check("a maxed ability is not offered", player.loadout.get_level(maxed) == maxed.get_max_level() and not offered_again,
		"level %d of %d" % [player.loadout.get_level(maxed), maxed.get_max_level()])


func _test_forms() -> void:
	section("Forms, reroll and banish")
	var slash: Ability = player.loadout.find(player.ability_pool.find(&"severing_slash"))
	slash.restore({}, [])
	check("a fresh ability owes no form", slash.get_owed_milestone() == 0)
	raise(&"severing_slash", "damage", 5)
	check("level 6 owes a form", slash.level == 6 and slash.get_owed_milestone() == 6, "level %d owes %d" % [slash.level, slash.get_owed_milestone()])
	var forms: Array[AbilityMilestone] = slash.definition.get_milestone_options(6)
	check("a milestone offers two forms", forms.size() == 2, "%d forms" % forms.size())
	slash.choose_milestone(forms[1])
	check("Heavy Edge multiplies the damage", is_equal_approx(slash.value("damage"), 25.0 * 1.6), "%.1f" % slash.value("damage"))
	raise(&"severing_slash", "damage", 1)
	check("later upgrades are multiplied too", is_equal_approx(slash.value("damage"), 28.0 * 1.6), "%.1f" % slash.value("damage"))
	check("a form is chosen once", slash.get_owed_milestone() == 0)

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
	section("Classes")
	var classes: PlayerClasses = player.classes
	var catalog: ClassCatalog = classes.catalog
	check("a run starts with no class", classes.current == null and classes.get_display_name() == "Core-Touched")
	# Six Blade cards were given above. The class comes with the next level.
	check("six Blade cards make the Severer available", classes.get_available() == [catalog.find(&"severer")])
	var might: int = player.stats.get_points(PlayerStats.Attribute.MIGHT)
	_gain_level()
	await frames(3)
	check("the class is adopted on level-up", classes.current == catalog.find(&"severer"), classes.get_display_name())
	check("the Severer gets Judgement Cut on the left button",
		player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"judgement_cut")
	check("the Severer gets its traits", player.traits.has(&"execute") and player.traits.has(&"wave_pierce"))
	_gain_level()
	await frames(3)
	check("the class adds attribute points each level",
		player.stats.get_points(PlayerStats.Attribute.MIGHT) == might + 1,
		"Might %d -> %d" % [might, player.stats.get_points(PlayerStats.Attribute.MIGHT)])

	give(&"psychic_bolt")
	upgrade(&"psychic_bolt", 5)
	if player.experience.level < 16:
		check("the second class waits for level 16", classes.get_available().is_empty(), "level %d" % player.experience.level)
	while player.experience.level < 16:
		_gain_level()
		await frames(3)
	check("Blade and Force make the Sword Emperor", classes.current == catalog.find(&"sword_emperor"), classes.get_display_name())
	check("the Sword Emperor gets Kinetic Slam on the right button",
		player.skills.get_skill(SkillSlots.Slot.SECONDARY).definition.id == &"kinetic_slam")
	check("the Sword Emperor keeps the Severer's traits", player.traits.has(&"execute") and player.traits.has(&"thrown_slice"))


func _gain_level() -> void:
	player.experience.add(player.experience.get_needed_xp() - player.experience.current_xp)
