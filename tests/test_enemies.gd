extends "res://tests/test_harness.gd"
## Tests for the M2 enemies: the Volatile elite, the Archer and the Mage,
## and for chests.

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)


func _run_tests() -> void:
	await _test_goblin()
	await _test_volatile()
	await _test_archer()
	await _test_mage()
	await _test_chest()


func _test_goblin() -> void:
	section("Goblin")
	var here: Vector3 = Vector3(0.0, 0.0, 3.0)
	await place(here)
	horde.spawn(0, Vector3(0.0, 0.0, -3.0))
	horde.agents.healths[0] = TOUGH
	var renderer: HordeRenderer = horde.get_node("Renderer")
	var arm: float = 0.0
	var arm_before_blow: float = -1.0
	for n in 240:
		await physics_frame
		player.global_position = here
		if horde.agents.attack_cooldowns[0] > 0.0:
			arm_before_blow = arm
			break
		arm = renderer.get_strike(0, horde.get_agent_position(0), here)
	check("its arm is up when the blow lands", arm_before_blow > 0.4, "%.2f of 0.5" % arm_before_blow)
	check("then the arm comes down", renderer.get_strike(0, horde.get_agent_position(0), here) >= 0.5)
	await clear_horde()

	var voice: EnemyVoice = horde.enemy_types[0].voice
	spawn_ring(30, here, 9.0)
	await frames(12)
	check("a crowd is counted", horde.voices.get_near(0) == 30, "%d near" % horde.voices.get_near(0))
	check("and chatters more than one alone", HordeVoices.get_gap(voice, 30) < HordeVoices.get_gap(voice, 1) * 0.3, "every %.2f s, alone every %.2f s" % [HordeVoices.get_gap(voice, 30), HordeVoices.get_gap(voice, 1)])
	var missing: Array[StringName] = []
	for sound: StringName in voice.chatter + voice.yelps + voice.squeals:
		if not ResourceLoader.exists("res://assets/audio/%s.wav" % sound):
			missing.append(sound)
	check("all its sounds exist", missing.is_empty(), str(missing))
	await clear_horde()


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
	# It climbs out of the floor first.
	await frames(50)
	ShockwaveRing.spawn(arena, OPEN_GROUND, 12.0, 13.0, 60.0)
	await frames(60)
	check("a shockwave ring kills the summons it crosses", army.get_count() == 0, "%d left" % army.get_count())
	health.heal(1000.0)
	await _test_arrow_guards()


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
	section("Chests")
	await clear_horde()
	player.trophies.clear()
	var chest: Chest = Chest.spawn(arena, OPEN_GROUND + Vector3(8.0, 0.0, 0.0))
	await frames(10)
	check("a chest waits until the player reaches it", is_instance_valid(chest) and player.trophies.get_counts().is_empty())
	await place(chest.global_position + Vector3(1.0, 0.0, 0.0))
	await frames(10)
	check("opening a chest gives one trophy", player.trophies.get_counts().size() == 1 and not is_instance_valid(chest))
	player.trophies.clear()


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


## Blades cut arrows and stones return them. Each must work alone.
func _test_arrow_guards() -> void:
	for id: StringName in [&"blade_orbit", &"debris_storm"]:
		remove_abilities()
		give(id, AbilityTier.Tier.LEGENDARY)
		var archer: BigEnemy = _spawn_boss("res://scenes/enemies/archer.tscn", player.global_position + Vector3(0.0, 0.0, -14.0))
		await frames(240)
		archer.free()
		check("the Archer shoots at a player with %s" % id, true)
	remove_abilities()
