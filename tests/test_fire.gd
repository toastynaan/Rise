extends "res://tests/test_harness.gd"
## Tests the Fire school: each ability at every tier and form, the burning
## floor, the passives, the skills and every class step.
## Run with: tests/run_all.sh fire

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const FAR_AWAY: Vector3 = Vector3(-30.0, 0.0, 30.0)
const ABILITIES: Array[StringName] = [&"fireball", &"fire_ring", &"fireburst", &"flame_wave", &"burning_ground", &"flame_strike", &"flame_trail", &"ember_shot", &"flame_lance", &"cinder_spray", &"fire_mine", &"flame_aura"]
const PASSIVES: Array[StringName] = [&"wildfire", &"flashpoint", &"ashes"]
const BIG_ENEMY: PackedScene = preload("res://scenes/enemies/knight.tscn")
const BURNING: int = Status.Kind.BURNING


func _run_tests() -> void:
	await _test_tiers()
	await _test_floor()
	await _test_flight()
	await _test_fireball()
	await _test_ring()
	await _test_fireburst()
	await _test_wave()
	await _test_all_forms()
	await _test_ring_and_ground()
	await _test_strike()
	await _test_trail()
	await _test_passives()
	await _test_pyromancer()
	await _test_ashwalker()


## Every ability at every tier and both forms hurts something.
func _test_tiers() -> void:
	section("Every tier and form")
	for id in ABILITIES:
		var definition: AbilityDefinition = player.ability_pool.find(id)
		var top: int = AbilityTier.Tier.LEGENDARY
		if not definition.get_options(AbilityTier.Tier.MYTHIC, []).is_empty():
			top = AbilityTier.Tier.MYTHIC
		check("%s has the ranks its top tier allows" % id, definition.get_total_ranks() >= AbilityTier.MAX_RANK[top], "%d ranks" % definition.get_total_ranks())
		for tier in top + 1:
			for form in 2:
				if form == 1 and tier < AbilityTier.Tier.RARE:
					continue
				await _reset()
				_spawn_crowd()
				var before: float = player.damage_log.get_amount(id)
				var ability: Ability = TrainingBuild.set_ability(player, id, tier, form, 3)
				ability.set("_cooldown_left", 0.1)
				if id == &"flame_trail":
					await _run_circle(100)
				var dealt: bool = await _wait_for(func() -> bool: return player.damage_log.get_amount(id) > before, 180)
				await frames(50)
				check("%s, tier %d, form %d" % [id, tier, form], dealt, "%.0f damage" % (player.damage_log.get_amount(id) - before))


## The plain calls that the Fusions use.
func _test_floor() -> void:
	section("Burning floor and burning bodies")
	await _reset()
	var hit: HitInfo = _make_fire_hit(&"test_a", 10.0)
	var patches: FirePatches = FirePatches.find(self)
	var before: int = patches.count()
	var first: FirePatch = FirePatches.light(self, FAR_AWAY, 1.5, 5.0, hit)
	FirePatches.light(self, FAR_AWAY + Vector3(0.5, 0.0, 0.0), 1.5, 5.0, hit)
	check("light and count", patches.count() == before + 2)
	check("find", patches.find_nearest(FAR_AWAY, 1.0) == first and patches.find_near(FAR_AWAY, 3.0).size() == 2 and patches.find_from(&"test_a").size() == 2)
	var body: int = spawn_tough(FAR_AWAY)
	horde.bodies.hold(body, 5.0)
	await frames(75)
	var lost: float = TOUGH - horde.get_agent_health(0)
	check("two patches of one ability burn a body once a beat", lost > 15.0 and lost < 35.0, "lost %.0f" % lost)
	patches.put_out(first)
	check("put out", not first.is_burning() and patches.put_out_near(FAR_AWAY, 4.0) == 1 and patches.find_near(FAR_AWAY, 4.0).is_empty())
	for n in FirePatches.CAPACITY + 20:
		FirePatches.light(self, Vector3(n % 20 - 10, 0.0, 10.0), 0.6, 3.0, hit)
	check("never more than the cap", patches.count() <= FirePatches.CAPACITY, "%d patches" % patches.count())

	await _reset()
	for n in 5:
		horde.status.apply(spawn_tough(OPEN_GROUND + _around(n, 5, 4.0)), BURNING, 3.0, 1.0)
	spawn_tough(OPEN_GROUND + Vector3(5.0, 0.0, 0.0))
	await frames(30)
	var burn: BurnRules = BurnRules.find(self)
	check("who burns", burn.count() == 5 and burn.find_near(player.global_position, 8.0).size() == 5 and not burn.is_burning(5))
	check("for how long", burn.get_seconds(0) > 0.3 and burn.get_seconds(0) < 0.7, "%.2f s" % burn.get_seconds(0))
	burn.put_out(0)
	check("a body can be put out", not burn.is_burning(0) and burn.get_seconds(0) == 0.0)


## The Fireball flies like a bullet: fast and straight, at the nearest, and it
## bursts on what it really touches.
func _test_flight() -> void:
	section("Fireball in flight")
	await _reset()
	await _hold_crowd(OPEN_GROUND + Vector3(12.0, 0.0, 0.0), 8, 0.8)
	var nearest: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -10.0))
	horde.bodies.hold(nearest, 9.0)
	await frames(2)
	var shot: FireShot = await _throw_fireball()
	var start: Vector3 = shot.global_position
	var way: Vector3 = shot.get_velocity().normalized()
	check("it flies at the nearest, not at the thickest group", shot.get_direction().z < -0.9)
	var speed: float = shot.get_velocity().length()
	var furthest: float = 0.0
	while is_instance_valid(shot) and not shot.is_queued_for_deletion():
		furthest = maxf(furthest, (shot.global_position - start).cross(way).length())
		await physics_frame
	check("it flies fast and never leaves a straight line", speed > 40.0 and furthest < 0.05, "%.0f m/s, %.2f m off" % [speed, furthest])
	check("it burns whom it was thrown at", horde.get_agent_health(nearest) < TOUGH)

	await _reset()
	var hits: int = 0
	for n in 6:
		await clear_horde()
		var runner: int = spawn_tough(OPEN_GROUND + Vector3(-5.0 + 2.0 * n, 0.0, -9.0))
		await frames(20)
		shot = await _throw_fireball()
		await _wait_for(func() -> bool: return get_tree().get_nodes_in_group(FireShot.GROUP).is_empty(), 180)
		if horde.get_agent_health(runner) < TOUGH:
			hits += 1
	check("it hits enemies that are running", hits >= 5, "%d of 6" % hits)

	await _reset()
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(4.0, 6.0, 0.3)
	wall.add_child(shape)
	arena.add_child(wall)
	wall.global_position = OPEN_GROUND + Vector3(0.0, 3.0, -4.0)
	var behind: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -8.0))
	horde.bodies.hold(behind, 9.0)
	await frames(3)
	shot = await _throw_fireball()
	var last: Vector3 = Vector3.ZERO
	while is_instance_valid(shot) and not shot.is_queued_for_deletion():
		await physics_frame
		if is_instance_valid(shot):
			last = shot.global_position
	check("it bursts on a wall in its way", absf(last.z - wall.global_position.z) < 0.6 and is_equal_approx(horde.get_agent_health(behind), TOUGH), "%.1f m from the wall" % absf(last.z - wall.global_position.z))
	wall.queue_free()


## Lets the player throw one and returns it.
func _throw_fireball() -> FireShot:
	remove_abilities()
	var ability: Ability = TrainingBuild.set_ability(player, &"fireball", 0, 0, 1)
	ability.set("_cooldown_left", 0.01)
	await _wait_for(func() -> bool: return not get_tree().get_nodes_in_group(FireShot.GROUP).is_empty(), 30)
	silence_abilities()
	return get_tree().get_first_node_in_group(FireShot.GROUP) as FireShot


func _test_fireball() -> void:
	section("Fireball")
	await _reset()
	await _hold_crowd(Vector3(0.0, 0.0, -5.0), 8, 0.8)
	TrainingBuild.set_ability(player, &"fireball", 5, 2, 1)
	var ability: Ability = player.loadout.get_abilities()[0]
	ability.set("_fired", 4)
	ability.set("_cooldown_left", 0.05)
	await frames(12)
	var suns: Array[Node] = get_tree().root.find_children("*", "LittleSun", true, false)
	check("the fifth fireball is a sun", suns.size() == 1)
	silence_abilities()
	var sun: LittleSun = suns[0]
	check("it stops at the group and swells", await _wait_for(func() -> bool: return sun.is_swelling(), 170))
	var before: float = _get_total_loss()
	var get_suns: Callable = func() -> int: return get_tree().root.find_children("*", "LittleSun", true, false).size()
	check("then goes nova", await _wait_for(func() -> bool: return get_suns.call() == 0, 160))
	await frames(40)
	check("which hits hard", _get_total_loss() - before > 300.0, "%.0f damage" % (_get_total_loss() - before))

	await _reset()
	await _hold_crowd(Vector3(0.0, 0.0, -5.0), 8, 0.8)
	ability = TrainingBuild.set_ability(player, &"fireball", 4, 0, 1)
	ability.set("_fired", 4)
	ability.set("_cooldown_left", 0.05)
	await frames(12)
	silence_abilities()
	check("the sun of a Cluster Bomb breaks into three", get_suns.call() == 1 and await _wait_for(func() -> bool: return get_suns.call() == 3, 240))


func _test_ring() -> void:
	section("Fire Ring")
	await _reset()
	var near: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -2.6))
	horde.bodies.hold(near, 9.0)
	await frames(2)
	TrainingBuild.set_ability(player, &"fire_ring", 0, 0, 1)
	player.loadout.get_abilities()[0].make_ready()
	await frames(40)
	var band: FireRingBand = _find_node("FireRingBand") as FireRingBand
	check("a ring stays after the burst", band != null and band.is_standing())
	var band_id: int = band.get_instance_id() if band != null else 0
	var before: float = horde.get_agent_health(0)
	await frames(40)
	check("it goes on burning whoever stands in it", horde.get_agent_health(0) < before, "%.1f more" % (before - horde.get_agent_health(0)))
	await place(OPEN_GROUND + Vector3(6.0, 0.0, 0.0))
	await frames(3)
	check("it goes where the player goes", is_instance_valid(band) and band.global_position.distance_to(player.global_position) < 0.5)
	await clear_horde()
	check("and it burns out", await _wait_for(func() -> bool: return not is_instance_id_valid(band_id), 200))


func _test_fireburst() -> void:
	section("Fireburst")
	await _reset()
	var target: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -5.0))
	horde.bodies.hold(target, 9.0)
	horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(1.2, 0.0, -5.0)), 9.0)
	horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -8.5)), 9.0)
	await frames(2)
	TrainingBuild.set_ability(player, &"fireburst", 0, 0, 1)
	player.loadout.get_abilities()[0].make_ready()
	await _wait_for(func() -> bool: return _find_node("FireburstFuse") != null, 30)
	silence_abilities()
	check("the enemy glows before it bursts", is_equal_approx(horde.get_agent_health(0), TOUGH))
	await _wait_for(func() -> bool: return _find_node("FireburstFuse") == null, 60)
	check("then it burns that enemy and the one beside it, no one else", horde.get_agent_health(0) < TOUGH and horde.get_agent_health(1) < TOUGH and is_equal_approx(horde.get_agent_health(2), TOUGH))

	await _reset()
	for n in 5:
		horde.spawn(0, OPEN_GROUND + Vector3(1.3 * n, 0.0, -5.0))
		horde.agents.healths[n] = 1.0
		horde.bodies.hold(n, 9.0)
	await frames(2)
	TrainingBuild.set_ability(player, &"fireburst", 4, 1, 1)
	player.loadout.get_abilities()[0].make_ready()
	check("Chain Reaction runs through a row", await _wait_for(func() -> bool: return horde.get_count() == 0, 120), "%d left" % horde.get_count())


func _test_wave() -> void:
	section("Flame Wave")
	await _reset()
	for n in 3:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -3.0 - 1.8 * n)), 9.0)
	horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, 4.0)), 9.0)
	await frames(2)
	TrainingBuild.set_ability(player, &"flame_wave", 0, 0, 1)
	player.loadout.get_abilities()[0].make_ready()
	await _wait_for(func() -> bool: return _find_node("FlameWaveFront") != null, 30)
	silence_abilities()
	await _wait_for(func() -> bool: return _find_node("FlameWaveFront") == null, 90)
	var burned: int = 0
	for n in 3:
		if horde.get_agent_health(n) < TOUGH:
			burned += 1
	check("it burns everyone in its way", burned == 3, "%d of 3" % burned)
	check("and no one behind the player", is_equal_approx(horde.get_agent_health(3), TOUGH))


## Any forms of a move must work together, both Rare ones too.
func _test_all_forms() -> void:
	section("All forms at once")
	for id: StringName in [&"fire_ring", &"fireburst", &"flame_wave", &"flame_trail", &"ember_shot", &"flame_lance", &"cinder_spray", &"fire_mine", &"flame_aura"]:
		await _reset()
		_spawn_crowd()
		var before: float = player.damage_log.get_amount(id)
		var ability: Ability = TrainingBuild.set_ability(player, id, AbilityTier.Tier.LEGENDARY, 0, 3)
		ability.choose_milestone(ability.definition.get_options(AbilityTier.Tier.RARE, [])[1])
		ability.make_ready()
		if id == &"flame_trail":
			await _run_circle(100)
		var dealt: bool = await _wait_for(func() -> bool: return player.damage_log.get_amount(id) > before, 120)
		await frames(140)
		check("%s" % id, dealt, "%.0f damage" % (player.damage_log.get_amount(id) - before))


## The first node in the level whose script has this class name.
func _find_node(type: String) -> Node:
	for node in get_tree().root.find_children("*", "Node3D", true, false):
		var script: Script = node.get_script() as Script
		if script != null and script.get_global_name() == type and not node.is_queued_for_deletion():
			return node
	return null


func _test_ring_and_ground() -> void:
	section("Fire Ring and Burning Ground")
	await _reset()
	spawn_ring(8, OPEN_GROUND, 1.8)
	spawn_ring(16, OPEN_GROUND, 5.3)
	await frames(2)
	for i in horde.get_count():
		if horde.get_agent_position(i).distance_to(OPEN_GROUND) > 4.0:
			horde.agents.healths[i] = TOUGH
			horde.bodies.hold(i, 5.0)
	TrainingBuild.set_ability(player, &"fire_ring", 1, 0, 1)
	player.loadout.get_abilities()[0].set("_cooldown_left", 0.02)
	await frames(8)
	silence_abilities()
	check("bodies it kills set others alight where they land", await _wait_for(func() -> bool: return _count_burning() >= 3, 80), "%d burn" % _count_burning())

	await _reset()
	var field: BurningField = BurningField.new()
	field.feeds = true
	field.creeps = true
	field.burn(self, Vector3(0.0, 0.0, -4.0), 3.0, 2.0, _make_fire_hit(&"test_b", 0.0))
	horde.spawn(0, Vector3(0.0, 0.0, -4.0))
	await _hold_crowd(Vector3(7.0, 0.0, -4.0), 8, 0.8)
	var left: float = field.get_patch().time_left
	var kill: HitInfo = HitInfo.new()
	kill.damage = 100.0
	horde.damage_agent(0, kill, Vector3.ZERO)
	check("the dead feed the fire", field.get_patch().time_left > left)
	await frames(80)
	check("it creeps toward the crowd", field.get_patch().position.x > 0.7, "%.1f m" % field.get_patch().position.x)
	await frames(150)

	await _reset()
	await _hold_crowd(Vector3(0.0, 0.0, -5.0), 10, 1.5)
	TrainingBuild.set_ability(player, &"burning_ground", 4, 0, 1)
	player.loadout.get_abilities()[0].set("_cooldown_left", 0.02)
	check("Fire Whirl spins light enemies up", await _wait_for(func() -> bool: return _count_flag(HordeBodies.Flag.HANGING) >= 3, 120))


func _test_strike() -> void:
	section("Flame Strike")
	await _reset()
	horde.spawn(1, Vector3(0.0, 0.0, -5.0))
	horde.agents.healths[0] = TOUGH
	horde.agents.max_healths[0] = TOUGH
	for n in 6:
		horde.agents.healths[spawn_tough(Vector3(0.0, 0.0, -5.0) + _around(n, 6, 0.9))] = 500.0
	await frames(2)
	TrainingBuild.set_ability(player, &"flame_strike", 3, 0, 1)
	player.loadout.get_abilities()[0].set("_cooldown_left", 0.02)
	check("light enemies fly", await _wait_for(func() -> bool: return _count_flag(HordeBodies.Flag.FLYING) >= 2, 60))
	check("armor melts", horde.status.burn.is_melted(0))
	check("a crack stays", FirePatches.find(self).find_from(&"flame_strike").size() >= 1)
	silence_abilities()
	var hit: HitInfo = HitInfo.new()
	hit.damage = 100.0
	var before: float = horde.get_agent_health(0)
	horde.damage_agent(0, hit, Vector3.ZERO)
	check("and it takes 20% more from everything", is_equal_approx(before - horde.get_agent_health(0), 120.0), "lost %.0f" % (before - horde.get_agent_health(0)))

	await _reset()
	var knight: BigEnemy = _add_boss(Vector3(0.0, 0.0, -9.0))
	await frames(2)
	TrainingBuild.set_ability(player, &"flame_strike", 4, 0, 1)
	player.loadout.get_abilities()[0].set("_cooldown_left", 0.02)
	check("Fault Line runs to a boss and melts it", await _wait_for(func() -> bool: return knight.status.melted_time > 0.0, 120))
	check("and the boss burns", BurnRules.get_burning_bosses(self).size() == 1)
	knight.queue_free()


func _test_trail() -> void:
	section("Flame Trail")
	await _reset()
	TrainingBuild.set_ability(player, &"flame_trail", 1, 0, 1)
	await _run_circle(60)
	var trail: int = player.loadout.get_abilities()[0].call("get_trail").size()
	check("running leaves a trail", trail >= 3, "%d circles" % trail)
	var knight: BigEnemy = _add_boss(player.global_position + Vector3(1.0, 0.0, 0.0))
	knight.get_node("AI").set_physics_process(false)
	(player.get_node("Jump") as PlayerJump).request()
	await frames(20)
	var flared: bool = await _wait_for(func() -> bool:
		return player.loadout.get_abilities()[0].call("get_trail").any(func(patch: FirePatch) -> bool: return patch.flare > 0.5), 60)
	check("a landing makes it flare", flared)
	knight.queue_free()

	await _reset()
	for tier: int in [4, 5]:
		await _reset()
		TrainingBuild.set_ability(player, &"flame_trail", tier, 0, 1)
		# Run a circle around some light enemies and a Brute.
		var middle: Vector3 = Vector3(0.0, 0.0, 0.0)
		await _hold_crowd(middle, 6, 0.7)
		horde.spawn(1, middle)
		var brute: int = horde.get_count() - 1
		horde.agents.healths[brute] = TOUGH
		horde.agents.max_healths[brute] = TOUGH
		await _walk_loop(middle, 3.0)
		await frames(60)
		check("a closed loop erupts, tier %d" % tier, _count_airborne_or_hurt() >= 5, "%d hurt" % _count_airborne_or_hurt())


func _test_passives() -> void:
	section("Passives")
	await _reset()
	player.traits.add(&"flashpoint")
	await frames(2)
	var first: int = spawn_tough(FAR_AWAY)
	horde.bodies.hold(first, 9.0)
	horde.status.apply(first, BURNING, 9.0, 1.0)
	horde.bodies.hold(spawn_tough(FAR_AWAY + Vector3(1.2, 0.0, 0.0)), 9.0)
	await frames(200)
	check("Flashpoint waits", not horde.status.has(1, BURNING))
	check("then bursts and lights its neighbour", await _wait_for(func() -> bool: return horde.status.has(1, BURNING), 80))

	await _reset()
	player.traits.add(&"ashes")
	await frames(3)
	horde.spawn(0, OPEN_GROUND + Vector3(5.0, 0.0, 0.0))
	horde.status.apply(0, BURNING, 9.0, 100.0)
	await frames(40)
	var ashes: Node = player.get_node("FireRules/Ashes")
	check("a body that dies Burning leaves ash", ashes.call("get_heap_count") == 1)
	var rate: float = player.stats.get_cooldown_rate()
	await place(OPEN_GROUND + Vector3(4.0, 0.0, 0.0))
	check("walking through it speeds up attacks", player.stats.get_cooldown_rate() > rate + 0.2 and ashes.call("get_heap_count") == 0)
	await frames(200)
	check("for a moment", is_equal_approx(player.stats.get_cooldown_rate(), rate))


func _test_pyromancer() -> void:
	section("Pyromancer")
	await _reset()
	TrainingBuild.set_class(player, &"pyromancer", 0)
	await frames(2)
	var body: int = spawn_tough(FAR_AWAY)
	horde.damage_agent(body, _make_fire_hit(&"test_a", 1.0), Vector3.ZERO)
	horde.damage_agent(body, _make_fire_hit(&"test_a", 1.0), Vector3.ZERO)
	await frames(2)
	var quiet: float = player.damage_log.get_amount(&"combustion")
	horde.damage_agent(body, _make_fire_hit(&"test_b", 1.0), Vector3.ZERO)
	await frames(2)
	check("Combustion needs another fire ability", quiet == 0.0 and player.damage_log.get_amount(&"combustion") > 5.0)

	await _reset()
	TrainingBuild.set_class(player, &"pyromancer", 1)
	await frames(2)
	for n in 2:
		horde.status.apply(spawn_tough(FAR_AWAY + Vector3(n * 6.0, 0.0, 0.0)), BURNING, 1.9, 10.0)
	horde.status.apply(1, Status.Kind.CORRUPTED, 5.0, 0.0)
	await frames(120)
	var one: float = TOUGH - horde.get_agent_health(0)
	var two: float = TOUGH - horde.get_agent_health(1)
	check("Open Flame burns twice as fast", is_equal_approx(two, one * 2.0), "%.0f against %.0f" % [two, one])

	await _reset()
	TrainingBuild.set_class(player, &"pyromancer", 3)
	await frames(2)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.start_cooldown()
	for n in 32:
		horde.status.apply(spawn_tough(FAR_AWAY + _around(n, 32, 3.0 + n % 3)), BURNING, 5.0, 2.0)
	await frames(5)
	check("Critical Mass flares", _get_worst_loss() > 8.0, "%.0f damage" % _get_worst_loss())
	check("and makes Meteor ready", skill.is_ready())

	await _reset()
	TrainingBuild.set_class(player, &"pyromancer", 4)
	await frames(2)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	var most: int = 0
	for n in 60:
		await physics_frame
		most = maxi(most, get_tree().root.find_children("*", "FallingMeteor", true, false).size())
	check("Meteor comes as a shower", most >= 3, "%d in the air at once" % most)
	await frames(60)
	check("and leaves fires", FirePatches.find(self).find_from(&"meteor").size() >= 4)

	await _reset()
	TrainingBuild.set_class(player, &"pyromancer", 5)
	await frames(2)
	horde.status.apply(spawn_tough(FAR_AWAY), BURNING, 0.5, 1.0)
	await frames(120)
	check("Undying Flame never goes out", horde.status.has(0, BURNING))


func _test_ashwalker() -> void:
	section("Ashwalker")
	await _reset()
	TrainingBuild.set_class(player, &"ashwalker", 1)
	await frames(2)
	health.invulnerable = false
	for softened: bool in [false, true]:
		health.heal(1000.0)
		await clear_horde()
		spawn_tough(player.global_position + Vector3(0.6, 0.0, 0.0))
		if softened:
			horde.status.apply(0, Status.Kind.CORRUPTED, 9.0, 0.0)
		var full: float = health.get_current_health()
		await _wait_for(func() -> bool: return health.get_current_health() < full, 90)
		var lost: float = full - health.get_current_health()
		check("a hit %s" % ("from an enemy with a state is softer" if softened else "from any other is not"), is_equal_approx(lost, 4.8 if softened else 6.0), "%.1f" % lost)
	health.invulnerable = true

	await _reset()
	TrainingBuild.set_class(player, &"ashwalker", 0)
	await frames(2)
	var rate: float = player.stats.get_cooldown_rate()
	for n in 16:
		horde.status.apply(spawn_tough(OPEN_GROUND + _around(n, 16, 3.5)), BURNING, 9.0, 1.0)
	check("Heat speeds up attacks", await _wait_for(func() -> bool: return player.stats.get_cooldown_rate() > rate + 0.4, 120))
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(45)
	check("Detonate blows them up", _get_worst_loss() > 45.0 and not player.skills.get_skill(SkillSlots.Slot.PRIMARY).is_ready(), "%.0f damage" % _get_worst_loss())

	await _reset()
	TrainingBuild.set_class(player, &"ashwalker", 3)
	await frames(2)
	health.invulnerable = false
	health.heal(1000.0)
	health.take_damage(60.0)
	health.invulnerable = true
	await clear_horde()
	spawn_ring(6, OPEN_GROUND, 2.5)
	await frames(2)
	health.invulnerable = false
	health.block_damage_for(0.0)
	await frames(130)
	await clear_horde()
	health.invulnerable = true
	check("Backblaze answers a hit", player.damage_log.get_amount(&"backblaze") > 0.0)

	await _reset()
	TrainingBuild.set_class(player, &"ashwalker", 4)
	await frames(2)
	for n in 6:
		horde.status.apply(spawn_tough(OPEN_GROUND + _around(n, 6, 5.0)), BURNING, 9.0, 1.0)
	await frames(3)
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).make_ready()
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(45)
	check("Scorched Earth leaves fires", FirePatches.find(self).find_from(&"detonate").size() >= 5, "%d fires, %.0f damage" % [FirePatches.find(self).find_from(&"detonate").size(), _get_worst_loss()])

	await _reset()
	TrainingBuild.set_class(player, &"ashwalker", 5)
	await frames(2)
	for n in 20:
		horde.status.apply(spawn_tough(OPEN_GROUND + _around(n, 20, 3.5)), BURNING, 20.0, 1.0)
	var crowd: PlayerCrowdPush = player.get_node("CrowdPush")
	check("Heart of the Volcano: the crowd cannot push", await _wait_for(func() -> bool: return crowd.is_ignored, 180))
	check("and what touches the player burns", await _wait_for(func() -> bool: return player.damage_log.get_amount(&"heart_of_the_volcano") > 0.0, 180))
	await clear_horde()
	check("it ends when the player cools", await _wait_for(func() -> bool: return not crowd.is_ignored, 240))

	await _reset()
	TrainingBuild.set_class(player, &"ashwalker", 0)
	await frames(2)
	for n in 5:
		spawn_tough(OPEN_GROUND + Vector3(0.4 * (n - 2), 0.0, -4.0))
	Input.action_press("move_forward")
	await frames(2)
	player.skills.press(SkillSlots.Slot.MOVEMENT)
	await frames(20)
	release_all()
	check("Comet Step carries the player through", player.global_position.distance_to(OPEN_GROUND) > 7.0, "%.1f m" % player.global_position.distance_to(OPEN_GROUND))
	check("burns whom it passes and leaves flames", _count_burning() >= 4 and FirePatches.find(self).find_from(&"comet_step").size() >= 6)


func _reset() -> void:
	release_all()
	remove_abilities()
	TrainingBuild.clear_class(player)
	for passive in PASSIVES:
		player.traits.remove(passive)
	await clear_horde()
	for patch in FirePatches.find(self).all:
		patch.die_down()
	await place(OPEN_GROUND)


## Polls until `is_done` returns true. Returns false after `limit` ticks.
func _wait_for(is_done: Callable, limit: int) -> bool:
	for n in limit:
		if is_done.call():
			return true
		await physics_frame
	return is_done.call()


func _make_fire_hit(source: StringName, damage: float) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.damage = damage
	hit.school = Schools.School.FIRE
	hit.source = source
	hit.status = Status.Kind.BURNING
	hit.status_time = 3.0
	hit.status_power = 0.1
	return hit


func _around(n: int, total: int, radius: float) -> Vector3:
	var angle: float = TAU * n / total
	return Vector3(cos(angle), 0.0, sin(angle)) * radius


## Tough enemies near the player and in a group further off, with a Brute.
func _spawn_crowd() -> void:
	for n in 12:
		spawn_tough(OPEN_GROUND + _around(n, 12, 2.2))
	for n in 14:
		spawn_tough(Vector3(0.0, 0.0, -6.0) + _around(n, 14, 1.0 + n % 3))
	horde.spawn(1, Vector3(4.0, 0.0, -3.0))
	horde.agents.healths[horde.get_count() - 1] = TOUGH
	horde.agents.max_healths[horde.get_count() - 1] = TOUGH


## Tough enemies around a place that stay where they are.
func _hold_crowd(center: Vector3, count: int, radius: float) -> void:
	for n in count:
		horde.bodies.hold(spawn_tough(center + _around(n, count, radius)), 9.0)
	await frames(2)


func _run_circle(ticks: int) -> void:
	var actions: Array[String] = ["move_forward", "move_right", "move_back", "move_left"]
	for n in 4:
		Input.action_press(actions[n])
		await frames(ticks / 4)
		Input.action_release(actions[n])


## Moves the player around a place at running speed.
func _walk_loop(center: Vector3, radius: float) -> void:
	var trail: Ability = player.loadout.get_abilities()[0]
	trail.set("_last_place", Vector3.INF)
	var steps: int = 170
	Input.action_press("move_forward")
	for n in steps:
		player.global_position = center + _around(n, steps - 20, radius)
		await physics_frame
	release_all()


func _add_boss(position: Vector3) -> BigEnemy:
	var enemy: BigEnemy = BIG_ENEMY.instantiate()
	arena.add_child(enemy)
	enemy.global_position = position
	return enemy


func _count_burning() -> int:
	var count: int = 0
	for i in horde.get_count():
		if horde.get_agent_health(i) > 0.0 and horde.status.has(i, BURNING):
			count += 1
	return count


func _count_flag(flags: int) -> int:
	var count: int = 0
	for i in horde.get_count():
		if horde.agents.body_flags[i] & flags:
			count += 1
	return count


## Enemies hurt by more than the trail itself.
func _count_airborne_or_hurt() -> int:
	var count: int = 0
	for i in horde.get_count():
		if horde.agents.max_healths[i] - horde.get_agent_health(i) >= 10.0:
			count += 1
	return count


func _get_worst_loss() -> float:
	var worst: float = 0.0
	for i in horde.get_count():
		worst = maxf(worst, horde.agents.max_healths[i] - horde.get_agent_health(i))
	return worst


func _get_total_loss() -> float:
	var total: float = 0.0
	for i in horde.get_count():
		total += horde.agents.max_healths[i] - horde.get_agent_health(i)
	return total
