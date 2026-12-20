extends "res://tests/test_harness.gd"
## Progression checks: upgrades, tags, synergies, XP orbs, the build summary
## and the level-up screen.

const OPEN_FLOOR: Vector3 = Vector3(0.0, 0.2, 14.0)
const LEVEL_UP_SCREEN: String = "res://scenes/ui/level_up_screen.tscn"

var _experience: Experience
var _upgrades: UpgradeManager
var _health: HealthComponent


func _run_tests() -> void:
	_experience = player.get_node("Experience")
	_upgrades = player.get_node("Upgrades")
	_health = player.get_node("Health")
	await _test_builds()
	await _test_every_upgrade_applies()
	await _test_upgrade_effects_in_play()
	await _test_xp_orb()
	await _test_build_summary()
	await _test_level_up_screen()


func _load_upgrade(id: String) -> UpgradeDefinition:
	return load("res://resources/upgrades/%s.tres" % id)


func _test_builds() -> void:
	section("tags, prerequisites and synergies")
	var synergies: SynergyManager = player.get_node("Synergies")
	var crimson_edge: SynergyDefinition = load("res://resources/synergies/crimson_edge.tres")
	var sword_lifesteal: HealOnHit = player.get_node("SwordLifesteal")
	var third_blade: UpgradeDefinition = _load_upgrade("third_blade")
	check("an upgrade is not offered before the upgrade it requires", not _upgrades.is_eligible(third_blade) and not _upgrades.get_choices(99).has(third_blade))

	_upgrades.acquire(_load_upgrade("sharpened_steel"))
	_upgrades.acquire(_load_upgrade("sharpened_steel"))
	_upgrades.acquire(_load_upgrade("bloodlust"))
	check("each stack of an upgrade counts toward its tags", _upgrades.get_tag_count(&"martial") == 2 and _upgrades.get_tag_count(&"blood") == 1)
	check("a synergy stays locked until every tag is met", not synergies.is_active(crimson_edge) and sword_lifesteal.heal_amount == 0.0)

	_upgrades.acquire(_load_upgrade("vitality"))
	check("the synergy unlocks when the last tag is met", synergies.is_active(crimson_edge))

	await place(OPEN_FLOOR)
	var dummy: EnemyBody = await spawn_grunt(OPEN_FLOOR + Vector3(0.0, 0.0, -1.5), false)
	_health.take_damage(30.0)
	var health_before: float = _health.get_current_health()
	await attack_and_wait()
	check("Crimson Edge: a sword hit heals the player", is_equal_approx(_health.get_current_health() - health_before, sword_lifesteal.heal_amount), "healed=%.1f" % (_health.get_current_health() - health_before))
	dummy.free()


## Catches an upgrade whose target node or variable was renamed. Takes every
## upgrade in the pool once, in pool order.
func _test_every_upgrade_applies() -> void:
	section("upgrade pool")
	for upgrade: UpgradeDefinition in _upgrades.pool.upgrades:
		var stacks_before: int = _upgrades.get_stacks(upgrade)
		var values_before: Array[float] = []
		for effect: ModifyValueEffect in upgrade.effects:
			values_before.append(_read_effect_target(effect))
		_upgrades.acquire(upgrade)

		var all_changed: bool = _upgrades.get_stacks(upgrade) == stacks_before + 1
		for i in upgrade.effects.size():
			if is_equal_approx(_read_effect_target(upgrade.effects[i]), values_before[i]):
				all_changed = false
		check("%s applies" % upgrade.display_name, all_changed)

	var maxed: UpgradeDefinition = _load_upgrade("second_blade")
	check("an upgrade at max stacks is no longer offered", not _upgrades.is_eligible(maxed) and not _upgrades.get_choices(99).has(maxed))


## The current value an effect points at. NAN if the node is missing.
func _read_effect_target(effect: ModifyValueEffect) -> float:
	var node: Node = player.get_node_or_null(effect.target_node)
	if node == null or not effect.property in node:
		return NAN
	return node.get(effect.property)


## Spot checks that upgraded values really change what happens in play.
## Every upgrade was taken at least once by the tests above.
func _test_upgrade_effects_in_play() -> void:
	section("upgrade effects in play")
	await frames(2)
	check("Second Blade and Third Blade make three blades", blades.get_node("Orbit").get_child_count() == 3)

	_health.take_damage(40.0)
	var health_before: float = _health.get_current_health()
	_health.take_damage(10.0)
	check("Iron Skin reduces damage taken", is_equal_approx(health_before - _health.get_current_health(), 9.0))

	await place(OPEN_FLOOR)
	var dummy: EnemyBody = await spawn_grunt(OPEN_FLOOR + Vector3(0.0, 0.0, -1.5), false)
	var dummy_health: HealthComponent = dummy.get_node("Health")
	dummy_health.max_health = 200.0
	var attacker: MeleeAttacker = combat.get_node("MeleeAttacker")
	await attack_and_wait()
	var sword_damage: float = dummy_health.max_health - dummy_health.get_current_health()
	var expected_damage: float = combat.weapon.combo_steps[0].damage * attacker.damage_multiplier
	check("sword damage upgrades raise sword damage", attacker.damage_multiplier > 1.5 and is_equal_approx(sword_damage, expected_damage), "damage=%.1f" % sword_damage)

	var surged: bool = blades.speed_multiplier > 2.0
	await frames(130)
	check("Spellblade: a sword hit speeds the blades up for a short time", surged and blades.speed_multiplier == 1.0)

	var heal_on_kill: HealOnKill = player.get_node("HealOnKill")
	health_before = _health.get_current_health()
	dummy_health.take_damage(dummy_health.max_health)
	check("Bloodlust heals when an enemy dies", is_equal_approx(_health.get_current_health() - health_before, heal_on_kill.heal_amount), "healed=%.1f" % (_health.get_current_health() - health_before))


func _test_xp_orb() -> void:
	section("xp orb")
	# The dummy killed above dropped an orb next to the player.
	var xp_before: int = _experience.get_xp()
	await frames(60)
	check("a dead enemy's XP orb flies to the player and gives XP", _experience.get_xp() > xp_before, "xp %d -> %d" % [xp_before, _experience.get_xp()])


func _test_build_summary() -> void:
	section("build summary")
	var screen: BuildSummaryScreen = arena.get_node("BuildSummaryScreen")
	await tap("build_summary")
	await frames(2)
	var active_lines: int = 0
	for line: Label in screen.get_node("%SynergyList").get_children():
		if line.text.contains("ACTIVE"):
			active_lines += 1
	var upgrade_lines: int = screen.get_node("%UpgradeList").get_child_count()
	check("Tab opens the build summary and pauses the game", screen.is_open() and get_tree().paused)
	check("it lists the upgrades and marks both synergies active", upgrade_lines > 0 and active_lines == 2, "upgrade lines=%d active=%d" % [upgrade_lines, active_lines])
	await tap("build_summary")
	await frames(2)
	check("Tab closes it and resumes the game", not screen.is_open() and not get_tree().paused)


func _test_level_up_screen() -> void:
	section("level-up screen")
	var screen_scene: PackedScene = load(LEVEL_UP_SCREEN)
	var screen: LevelUpScreen = screen_scene.instantiate() as LevelUpScreen
	arena.add_child(screen)
	var level_before: int = _experience.get_level()

	_experience.add_xp(_experience.get_xp_needed())
	await process_frame
	var cards: Array[Node] = screen.get_node("%CardRow").get_children()
	check("levelling up pauses the game and offers three choices", _experience.get_level() == level_before + 1 and get_tree().paused and screen.is_open() and cards.size() == 3, "cards=%d" % cards.size())

	var first_card: UpgradeCard = cards[0] as UpgradeCard
	var was_disabled: bool = first_card.disabled
	await get_tree().create_timer(screen.input_delay + 0.1).timeout
	check("the cards ignore input for a moment after they appear", was_disabled and not first_card.disabled)

	var acquired: Array[UpgradeDefinition] = []
	_upgrades.upgrade_acquired.connect(func(upgrade: UpgradeDefinition, _stacks: int) -> void: acquired.append(upgrade))
	(cards[0] as UpgradeCard).pressed.emit()
	await process_frame
	check("picking a card applies that upgrade and resumes the game", acquired.size() == 1 and not get_tree().paused and not screen.is_open())
