extends "res://tests/test_harness.gd"
## Tests for the M2 enemies: the Volatile elite, the Archer and the Mage,
## and for chests.

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)


func _run_tests() -> void:
	await _test_volatile()
	await _test_archer()
	await _test_mage()
	await _test_chest()


func _test_volatile() -> void:
	section("Volatile elite")
	await place(OPEN_GROUND)
	health.invulnerable = false
	horde.spawn(3, OPEN_GROUND + Vector3(0.0, 0.0, -3.0))
	await frames(2)
	var kill: HitInfo = HitInfo.new()
	kill.damage = 100000.0
	horde.damage_agent(0, kill, Vector3.FORWARD)
	await frames(30)
	check("its death marks the ground first", health.get_ratio() == 1.0 and _count(HazardCircle) == 1,
		"health at %.0f%%, %d circles" % [health.get_ratio() * 100.0, _count(HazardCircle)])
	await frames(60)
	check("the blast hurts the player", health.get_ratio() < 1.0, "health at %.0f%%" % (health.get_ratio() * 100.0))
	health.invulnerable = true
	health.heal(1000.0)

	# The crowd gathers on the player, who stands where the blast will be.
	horde.spawn(3, OPEN_GROUND + Vector3(0.0, 0.0, -1.0))
	for n in 6:
		horde.spawn(0, OPEN_GROUND + Vector3(n - 2.5, 0.0, -3.0))
	await frames(2)
	horde.damage_agent(0, kill, Vector3.FORWARD)
	await frames(90)
	check("the blast kills enemies near it", horde.get_count() == 0, "%d of 6 left" % horde.get_count())
	health.invulnerable = false
	await clear_horde()


func _test_archer() -> void:
	section("Archer")
	await place(OPEN_GROUND)
	var archer: BigEnemy = _spawn_boss("res://scenes/enemies/archer.tscn", OPEN_GROUND + Vector3(0.0, 0.0, -14.0))
	await frames(260)
	check("a volley hurts a player who stands still", health.get_ratio() < 1.0, "health at %.0f%%" % (health.get_ratio() * 100.0))
	var before: float = archer.get_flat_distance_to(player.global_position)
	await place(archer.global_position + Vector3(0.0, 0.0, 3.0))
	await frames(80)
	var after: float = archer.get_flat_distance_to(player.global_position)
	check("the Archer runs when the player closes in", after > 8.0, "%.1f m away, was %.1f m" % [after, before])
	archer.free()
	health.heal(1000.0)

	# Boss attacks reach the army too.
	army.raise(ArmySim.Unit.WARRIOR, OPEN_GROUND + Vector3(6.0, 0.0, 0.0))
	await frames(3)
	ShockwaveRing.spawn(arena, OPEN_GROUND, 12.0, 13.0, 60.0)
	await frames(60)
	check("a shockwave ring kills the summons it crosses", army.get_count() == 0, "%d left" % army.get_count())
	health.heal(1000.0)


func _test_mage() -> void:
	section("Mage")
	await place(OPEN_GROUND)
	var mage: BigEnemy = _spawn_boss("res://scenes/enemies/mage.tscn", OPEN_GROUND + Vector3(0.0, 0.0, -14.0))
	var most_circles: int = 0
	for n in 30:
		await frames(10)
		most_circles = maxi(most_circles, _count(HazardCircle))
	check("the Mage marks circles on the ground", most_circles >= 3, "%d at once" % most_circles)
	check("a circle hurts a player who stands still", health.get_ratio() < 1.0, "health at %.0f%%" % (health.get_ratio() * 100.0))
	var hit: HitInfo = HitInfo.new()
	hit.damage = mage.health.max_health * 0.6
	mage.take_hit(hit, Vector3.FORWARD)
	await frames(5)
	var gap: float = mage.get_flat_distance_to(player.global_position)
	check("the Mage blinks away when hurt", gap > 20.0, "%.1f m from the player" % gap)
	mage.free()
	health.invulnerable = true
	health.heal(1000.0)


func _test_chest() -> void:
	section("Chests and rarity")
	await frames(120)
	give(&"severing_slash")
	var slash: AbilityDefinition = player.ability_pool.find(&"severing_slash")
	var always_rare: bool = true
	for n in 20:
		for card in level_up.dealer.deal(3, CardRarity.Tier.EPIC):
			if card.rarity < CardRarity.Tier.EPIC or _count_steps(card) < 2:
				always_rare = false
	check("a chest's cards are never below its rarity", always_rare)

	var legendary: ChoiceOption = ChoiceOption.for_ability(slash, player.loadout.find(slash), CardRarity.Tier.LEGENDARY)
	level_up.dealer.apply(legendary)
	check("a Legendary card gives four upgrade steps on two numbers", player.loadout.get_level(slash) == 5 and legendary.rolls.size() == 2,
		"level %d, %s" % [player.loadout.get_level(slash), legendary.rolls])
	check("it counts as one card toward a class", player.loadout.get_school_cards(Schools.School.BLADE) == 2,
		"%d cards" % player.loadout.get_school_cards(Schools.School.BLADE))

	var levels_before: int = _get_total_levels()
	var chest: Chest = Chest.spawn(arena, OPEN_GROUND + Vector3(8.0, 0.0, 0.0), CardRarity.Tier.RARE)
	await frames(10)
	check("a chest waits until the player reaches it", is_instance_valid(chest) and _get_total_levels() == levels_before)
	await place(chest.global_position + Vector3(1.0, 0.0, 0.0))
	await frames(10)
	check("opening a chest gives a card of two levels or more", _get_total_levels() >= levels_before + 2,
		"%d levels, was %d" % [_get_total_levels(), levels_before])


func _spawn_boss(path: String, position: Vector3) -> BigEnemy:
	var boss: BigEnemy = (load(path) as PackedScene).instantiate() as BigEnemy
	arena.add_child(boss)
	boss.global_position = position
	boss.reset_physics_interpolation()
	return boss


func _count(kind: Variant) -> int:
	var total: int = 0
	for child in arena.get_children():
		if is_instance_of(child, kind):
			total += 1
	return total


func _get_total_levels() -> int:
	var total: int = 0
	for ability in player.loadout.get_abilities():
		total += ability.level
	return total


## How many upgrade steps a card gives. A new ability counts as one.
func _count_steps(card: ChoiceOption) -> int:
	var total: int = 0
	if player.loadout.find(card.payload as AbilityDefinition) == null:
		total = 1
	for stat: String in card.rolls:
		total += card.rolls[stat]
	return total
