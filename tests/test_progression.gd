extends "res://tests/test_harness.gd"
## Tests experience, level-ups, cards, attributes and classes.
## Run with: tests/run_all.sh progression


func _run_tests() -> void:
	await _test_experience()
	_test_formulas()
	await _test_attributes()
	await _test_cards()
	await _test_forms()
	_test_evolutions()
	await _test_classes()
	await _test_trophies()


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
	check("levels never end, and cost ever more", experience.get_cost(45) == 948 and experience.get_cost(180) == 1896, "%d and %d" % [experience.get_cost(45), experience.get_cost(180)])
	check("each level costs more", experience.get_needed_xp() > needed, "%d then %d" % [needed, experience.get_needed_xp()])
	check("before a class, an even level gives a free point", player.stats.free_points == 1)
	experience.add(experience.get_needed_xp() - experience.current_xp)
	await frames(3)
	check("an odd level gives none", experience.level == 3 and player.stats.free_points == 1, "%d points" % player.stats.free_points)
	check("a level gives one card", player.loadout.get_abilities().size() + player.traits.get_all().size() >= 1
		or player.skills.get_skill(SkillSlots.Slot.MOVEMENT) != null)


## Worked examples of how bonuses and grades add up.
func _test_formulas() -> void:
	section("Formulas")
	check("+50% at grade B turns 10 into 15", is_equal_approx(10.0 * StatFormulas.get_scale(0.5), 15.0))
	check("grade A uses it one and a half times", is_equal_approx(StatFormulas.get_scale(0.5, 1.5), 1.75))
	check("+100% size is 1.4 times as wide", is_equal_approx(StatFormulas.get_length_scale(1.0), sqrt(2.0)))
	check("25 evasion dodges 20%", is_equal_approx(StatFormulas.get_evade_chance(25.0), 0.2))
	check("100 armor halves damage", is_equal_approx(StatFormulas.get_armor_scale(100.0), 0.5))
	check("90 luck is 50%", is_equal_approx(StatFormulas.get_luck_chance(90.0), 0.5))


func _test_attributes() -> void:
	section("Attributes")
	var stats: PlayerStats = player.stats
	var speed: float = player.get_node("Walk").run_speed
	stats.grant_free_points(3)
	check("a free point can be spent", stats.spend_free_point(PlayerStats.Attribute.MIGHT))
	check("Might raises damage", is_equal_approx(player.offense.make_hit(HitInfo.Kind.BLUNT, 100.0, 0.0).damage, 101.0))
	check("Might raises every school alike", is_equal_approx(player.offense.make_hit(HitInfo.Kind.BLUNT, 100.0, 0.0, Schools.School.FIRE).damage, 101.0))
	stats.spend_free_point(PlayerStats.Attribute.AGILITY)
	stats.spend_free_point(PlayerStats.Attribute.VITALITY)
	check("Agility raises run speed", player.get_node("Walk").run_speed > speed)
	check("Agility leaves attack speed alone", is_equal_approx(stats.get_cooldown_rate(), 1.0))
	stats.add_points(PlayerStats.Attribute.DEXTERITY, 100)
	check("100 Dexterity doubles attack speed", is_equal_approx(stats.get_cooldown_rate(), 2.0))
	stats.add_points(PlayerStats.Attribute.DEXTERITY, -100)
	stats.set_bonus(&"test", PlayerStats.Bonus.ARMOR, 100.0)
	check("armor reaches the player's health", is_equal_approx(health.damage_scale, 0.5))
	stats.set_bonus(&"test", PlayerStats.Bonus.ARMOR, 0.0)
	check("a bonus can be taken away", is_equal_approx(health.damage_scale, 1.0))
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

	var definition: AbilityDefinition = player.ability_pool.find(&"fireball")
	var bolt: Ability = player.loadout.find(definition)
	bolt.upgrade_evenly(5 - bolt.rank)
	check("rank 5 is the end of Common", bolt.rank == 5 and bolt.is_capped(), "rank %d" % bolt.rank)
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
	check("a higher tier allows more ranks", slash.get_max_rank() == 15)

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


func _test_evolutions() -> void:
	section("Choices that carry on, and mixed schools")
	remove_abilities()
	player.loadout.set_all_school_cards({})
	give(&"fireball")
	var ball: Ability = player.loadout.find(player.ability_pool.find(&"fireball"))
	ball.set_tier(AbilityTier.Tier.EPIC)
	check("Fireball has three forms", ball.get_owed_options().size() == 3)
	ball.choose_milestone(ball.definition.find_milestone(&"cluster_bomb"))
	ball.set_tier(AbilityTier.Tier.LEGENDARY)
	check("the sun of a Cluster Bomb breaks into three", ball.value("sun_breaks") == 3.0 and not ball.is_on("sun_ground"))
	check("four Blade cards open nothing", _count_open(ball, 4) == 0)
	check("five let it mix without the class", _count_open(ball, 5) == 1 and ball.get_open_transformation().id == &"piercing_flame")

	ball.upgrade_evenly(ball.get_max_rank() - ball.rank)
	ball.choose_milestone(ball.get_open_transformation())
	check("cards end at Legendary", ball.is_maxed())
	var before: float = ball.make_hit(HitInfo.Kind.BLUNT, 100.0, 0.0).damage
	level_up.dealer.apply(ChoiceOption.for_extra_rank(ball))
	var after: float = ball.make_hit(HitInfo.Kind.BLUNT, 100.0, 0.0).damage
	check("each further card gives 2% damage", is_equal_approx(after, before * 1.02), "%.1f to %.1f" % [before, after])


func _count_open(ability: Ability, cards: int) -> int:
	player.loadout.set_all_school_cards({Schools.School.FIRE: 5, Schools.School.BLADE: cards})
	if ability.get_open_transformation() == null:
		return 0
	return 1


func _test_classes() -> void:
	section("The class ladder")
	var classes: PlayerClasses = player.classes
	var catalog: ClassCatalog = classes.catalog
	check("a run starts with no class", classes.current == null and classes.get_display_name() == "Core-Touched")
	level_up.picker = func(_options: Array[ChoiceOption]) -> int: return 0
	await _reach_level(9)
	check("no class is offered before level 10", classes.current == null)

	remove_abilities()
	for id: StringName in [&"fireball", &"fire_ring", &"blood_lance", &"leech_swarm", &"ice_shards"]:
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
	check("it turns a basic into Burning Ground", player.loadout.find(player.ability_pool.find(&"burning_ground")) != null)
	check("it gives two passives", _count_picks() == 2, "%d" % _count_picks())

	player.loadout.set_all_school_cards({Schools.School.FIRE: 11, Schools.School.BLOOD: 9, Schools.School.FROST: 3})
	player.experience.level = 25
	level_up.picker = _pick_class.bind(&"steamcaller")
	await level_up._run_one_level()
	check("level 25 offers Rare classes of two schools", classes.current == catalog.find(&"steamcaller") and classes.tier == 2, classes.get_title())
	check("the class brings its Fusion", player.fusions.has(&"thermal_shock") and player.traits.has(&"thermal_shock"))
	var nova: Ability = player.loadout.find(player.ability_pool.find(&"fire_ring"))
	var row: Ability = player.loadout.find(player.ability_pool.find(&"glacier_breaker"))
	check("it remakes an ability of each school", nova != null and nova.new_name == "Whiteout" and row != null and row.new_name == "Boiling Fissure")
	check("its own abilities rise to its tier", nova.tier == 2 and row.tier == 2)
	check("Rare gives a third", _count_picks() == 3)

	var slots: int = player.loadout.get_abilities().size()
	player.experience.level = 50
	await level_up._run_one_level()
	var merged: Ability = player.loadout.find(player.ability_pool.find(&"geyser"))
	check("at Epic its two abilities can merge", merged != null and merged.tier == 3 and player.loadout.merge_count == 1)
	check("what was merged away is not dealt again", not level_up.dealer._can_offer(player.ability_pool.find(&"fire_ring")))
	var before: Array = player.loadout.get_abilities().map(func(ability: Ability) -> StringName: return ability.definition.id)
	ClassPowers.remake(player)
	var after: Array = player.loadout.get_abilities().map(func(ability: Ability) -> StringName: return ability.definition.id)
	check("a later evolution leaves the other abilities alone", before == after)
	check("a merge frees a slot, which a card may fill", player.loadout.get_abilities().size() <= slots)

	var saved: Dictionary = PlayerSnapshot.save(player)
	check("the climb carries passives, merges and Fusions", saved["passives"].size() + saved["passive_upgrades"].size() == 4 and saved["merges"] == 1 and saved["evolutions"] == 3 and &"thermal_shock" in saved["fusions"])


func _test_trophies() -> void:
	section("Trophies")
	var trophies: PlayerTrophies = player.trophies
	TrainingBuild.clear_class(player)
	remove_abilities()
	await clear_horde()
	await place(Vector3(0.0, 0.0, 3.0))
	check("a chest shows three different ones", _are_deals_right())
	trophies.take(&"giants_marrow")
	trophies.take(&"giants_marrow")
	trophies.take(&"twin_idol")
	check("they stack", is_equal_approx(player.stats.get_bonus(PlayerStats.Bonus.SIZE), 0.2) and player.stats.get_bonus(PlayerStats.Bonus.PROJECTILES) == 1.0)
	var saved: Dictionary = PlayerSnapshot.save(player)
	check("the next floor keeps them", saved["trophies"] == {&"giants_marrow": 2, &"twin_idol": 1})
	trophies.restore({&"giants_marrow": 1})
	trophies.clear()
	check("dropped, they give nothing", player.stats.get_bonus(PlayerStats.Bonus.SIZE) == 0.0)

	for n in 20:
		trophies.take(&"powder_keg")
	await frames(3)
	for n in 6:
		spawn_tough(Vector3(6.0, 0.0, 3.0) + Vector3.FORWARD.rotated(Vector3.UP, n) * 1.5)
	horde.spawn(0, Vector3(6.0, 0.0, 3.0))
	await frames(2)
	var kill: HitInfo = HitInfo.new()
	kill.damage = 1000.0
	horde.damage_circle(Vector3(6.0, 0.0, 3.0), 2.0, kill)
	await frames(5)
	check("Powder Keg explodes on a kill", player.damage_log.get_amount(&"powder_keg") > 10.0, "%.0f damage" % player.damage_log.get_amount(&"powder_keg"))
	trophies.clear()

	trophies.take(&"bowling_skull")
	await frames(200)
	check("the skull rolls through the crowd", player.damage_log.get_amount(&"bowling_skull") > 60.0, "%.0f damage" % player.damage_log.get_amount(&"bowling_skull"))
	trophies.clear()

	for n in 50:
		trophies.take(&"giants_knuckle")
	await frames(2)
	check("Giant's Knuckle hits 15 times as hard", is_equal_approx(horde.hit_bonus.get_scale(Vector3.ZERO, 0.5), 15.0))
	trophies.clear()
	check("and no more once it is gone", is_equal_approx(horde.hit_bonus.get_scale(Vector3.ZERO, 0.5), 1.0))

	trophies.take(&"masons_hammer")
	await frames(40)
	var wall: BreakableWall = arena.get_node("BreakableA")
	var before: int = WallChunk.live_count
	Destruction.blast(arena.get_tree(), wall.global_position + Vector3.UP, 3.0, 30.0)
	var own: int = wall.chunks.x * wall.chunks.y * wall.chunks.z
	check("Mason's Hammer throws the chunks once more", wall.is_broken() and WallChunk.live_count - before > own, "%d of %d" % [WallChunk.live_count - before, own])
	trophies.clear()

	for n in 10:
		trophies.take(&"war_drum")
	await clear_horde()
	spawner.target_count = 20
	spawner.spawn_rate = 60.0
	await frames(90)
	check("ten War Drums double the crowd", horde.get_count() > 30, "%d enemies" % horde.get_count())
	spawner.target_count = 0
	trophies.clear()
	await clear_horde()


func _are_deals_right() -> bool:
	for n in 40:
		var dealt: Array[TrophyDefinition] = player.trophies.deal(3)
		if dealt.size() != 3 or dealt[0] == dealt[1] or dealt[1] == dealt[2] or dealt[0] == dealt[2]:
			return false
	return true


func _count_picks() -> int:
	return player.passives.get_held().size() + player.passives.get_upgraded().size()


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
