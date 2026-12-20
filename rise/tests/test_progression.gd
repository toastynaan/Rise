extends "res://tests/test_harness.gd"
## Progression checks: XP orbs, levelling, the level-up screen, and upgrades.

const OPEN_FLOOR: Vector3 = Vector3(0.0, 0.2, 14.0)
const LEVEL_UP_SCREEN: String = "res://scenes/ui/level_up_screen.tscn"

var _experience: Experience
var _upgrades: UpgradeManager
var _health: HealthComponent


func _run_tests() -> void:
	_experience = player.get_node("Experience")
	_upgrades = player.get_node("Upgrades")
	_health = player.get_node("Health")
	await _test_every_upgrade_applies()
	await _test_upgrade_effects_in_play()
	await _test_xp_orb()
	await _test_level_up_screen()


## Catches an upgrade whose target node or variable was renamed.
func _test_every_upgrade_applies() -> void:
	section("upgrade pool")
	for upgrade: UpgradeDefinition in _upgrades.pool.upgrades:
		var effect: ModifyValueEffect = upgrade.effects[0] as ModifyValueEffect
		var node: Node = player.get_node_or_null(effect.target_node)
		var before: float = 0.0
		if node != null:
			before = node.get(effect.property)
		_upgrades.acquire(upgrade)
		var changed: bool = node != null and not is_equal_approx(node.get(effect.property), before)
		check("%s changes %s" % [upgrade.display_name, effect.property], changed and _upgrades.get_stacks(upgrade) == 1)

	var maxed: UpgradeDefinition = load("res://resources/upgrades/second_blade.tres")
	check("an upgrade at max stacks is no longer offered", not _upgrades.is_eligible(maxed) and not _upgrades.get_choices(99).has(maxed))


## Spot checks that upgraded values really change what happens in play.
## Every upgrade was taken once by the test above.
func _test_upgrade_effects_in_play() -> void:
	section("upgrade effects in play")
	await frames(2)
	check("Second Blade adds a second blade", blades.get_node("Orbit").get_child_count() == 2)

	var health_before: float = _health.get_current_health()
	_health.take_damage(10.0)
	check("Iron Skin reduces damage taken", is_equal_approx(health_before - _health.get_current_health(), 9.0))

	await place(OPEN_FLOOR)
	var dummy: EnemyBody = await spawn_grunt(OPEN_FLOOR + Vector3(0.0, 0.0, -1.5), false)
	var dummy_health: HealthComponent = dummy.get_node("Health")
	await attack_and_wait()
	var sword_damage: float = dummy_health.max_health - dummy_health.get_current_health()
	check("Sharpened Steel raises sword damage", is_equal_approx(sword_damage, combat.weapon.combo_steps[0].damage * 1.2), "damage=%.1f" % sword_damage)

	health_before = _health.get_current_health()
	dummy_health.take_damage(dummy_health.max_health)
	check("Bloodlust heals when an enemy dies", is_equal_approx(_health.get_current_health() - health_before, 4.0))


func _test_xp_orb() -> void:
	section("xp orb")
	# The dummy killed above dropped an orb next to the player.
	var xp_before: int = _experience.get_xp()
	await frames(60)
	check("a dead enemy's XP orb flies to the player and gives XP", _experience.get_xp() > xp_before, "xp %d -> %d" % [xp_before, _experience.get_xp()])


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
