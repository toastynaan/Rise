extends "res://tests/test_harness.gd"
## Tests for the floor: the run's phases, the raid clock, pacing, the
## bosses and the two ways a run ends. Runs on the real floor scene.

var run: RunDirector


func _get_scene_path() -> String:
	return "res://scenes/floors/floor_01.tscn"


func _run_tests() -> void:
	run = arena.get_node("Run")
	await _test_core_room()
	await _test_pacing()
	await _test_guardian_and_escape()
	await _test_breach()
	await _test_next_floor()


func _test_core_room() -> void:
	section("Core room")
	check("the run starts in the core room", run.phase == RunDirector.Phase.CORE_ROOM)
	await frames(60)
	check("nothing spawns before the core is touched", horde.get_count() == 0)
	await place(arena.get_node("Core").global_position + Vector3(0.0, 0.0, 2.0))
	await frames(10)
	check("touching the core gives one ability", player.loadout.get_abilities().size() == 1)
	check("touching the core starts the raid", run.phase == RunDirector.Phase.RAID)


func _test_pacing() -> void:
	section("Raid pacing")
	await frames(240)
	check("enemies spawn once the raid starts", horde.get_count() > 0, "%d alive" % horde.get_count())
	check("the floor opens with a handful of enemies", spawner.target_count <= 12, "target %d" % spawner.target_count)
	check("enemies do not grow yet", is_equal_approx(horde.health_scale, 1.0) and is_equal_approx(horde.damage_scale, 1.0))
	check("the first enemies are slow", horde.speed_scale < 0.8, "speed x%.2f" % horde.speed_scale)
	check("the floor opens with Crawlers only", spawner.mix[0] > 0.0 and spawner.mix[1] == 0.0 and spawner.mix[4] == 0.0, "mix %s" % spawner.mix)
	run.elapsed = 420.0
	run.time_left = 180.0
	await frames(5)
	check("the swarm peaks with three minutes left", spawner.target_count == 300, "target %d" % spawner.target_count)
	check("then the same enemy grows a little by the minute", horde.health_scale > 1.3 and horde.health_scale < 2.2 and horde.speed_scale > 1.05 and horde.damage_scale > 1.1,
		"health x%.2f, speed x%.2f, damage x%.2f" % [horde.health_scale, horde.speed_scale, horde.damage_scale])
	check("Brutes have joined", spawner.mix[1] > 0.0 and spawner.mix[4] == 0.0, "mix %s" % spawner.mix)
	var late_mix: PackedFloat32Array = PackedFloat32Array()
	late_mix.resize(horde.enemy_types.size())
	Ascent.plan.fill_mix(late_mix, run.floor_time - 30.0, run.floor_time)
	check("the next floor's Ghouls join near the end", late_mix[4] > 0.0 and late_mix[4] < late_mix[0], "mix %s" % late_mix)
	check("Lurker packs and elites have arrived", _count_type(2) > 0 and _count_type(3) > 0,
		"%d Lurkers, %d Volatiles" % [_count_type(2), _count_type(3)])
	check("the adventurers have arrived", get_tree().get_nodes_in_group(BigEnemy.GROUP).size() >= 2,
		"%d big enemies" % get_tree().get_nodes_in_group(BigEnemy.GROUP).size())


func _test_guardian_and_escape() -> void:
	section("Guardian and escape")
	var warden: BigEnemy = arena.get_node("SealWarden")
	var seal: Node3D = arena.get_node("ExitSeal")
	await place(seal.global_position)
	await frames(10)
	check("the sealed way up does not end the run", run.phase == RunDirector.Phase.RAID)

	# A crowd pushes a standing player a long way, even onto the seal.
	# Keep the player on one spot for the rest of this test.
	var spot: Vector3 = warden.global_position + Vector3(0.0, 0.0, 10.0)
	await place(spot)
	await _hold(spot, 30)
	check("the Warden wakes when the player is near", run.get_objective_text() == "Kill Aldren, the Rootbound", run.get_objective_text())
	# The swarm shoves the player about, so look at the whole six seconds.
	var start: Vector3 = warden.global_position
	var furthest: float = 0.0
	var saw_ring: bool = false
	for n in 90:
		await _hold(spot, 10)
		furthest = maxf(furthest, warden.global_position.distance_to(start))
		for child in arena.get_children():
			if child is ShockwaveRing:
				saw_ring = true
	check("the Warden walks at the player", furthest > 3.0, "moved %.1f m" % furthest)
	check("the Warden slams and sends out a ring", saw_ring)

	var hit: HitInfo = HitInfo.new()
	hit.damage = 100000.0
	warden.take_hit(hit, Vector3.FORWARD)
	await _hold(spot, 5)
	check("killing the Warden opens the way up", run.is_exit_open())
	check("the Warden drops experience", orbs.get_count() > 0)


func _test_breach() -> void:
	section("Core breach")
	var spot: Vector3 = player.global_position
	run.time_left = 0.5
	await _hold(spot, 60)
	check("the core breaks when the clock runs out", run.phase == RunDirector.Phase.BREACH)
	check("the adventurers teleport out", get_tree().get_nodes_in_group(BigEnemy.GROUP).is_empty())
	await _hold(spot, 30)
	check("every limit comes off", spawner.target_count >= 600 and horde.speed_scale > 1.0,
		"target %d, speed x%.2f" % [spawner.target_count, horde.speed_scale])

	var outcomes: Array[int] = []
	run.run_ended.connect(func(outcome: RunDirector.Outcome) -> void: outcomes.append(outcome))
	player.experience.restore(7, 3)
	await place(arena.get_node("ExitSeal").global_position)
	await frames(10)
	check("the way up is still open during the collapse", run.phase == RunDirector.Phase.ENDED and Ascent.depth == 2,
		"phase %d, floor %d, %.1f m from the seal" % [run.phase, Ascent.depth, player.global_position.distance_to(arena.get_node("ExitSeal").global_position)])
	check("climbing does not end the run", outcomes.is_empty(), "%s" % [outcomes])


func _test_next_floor() -> void:
	section("The next floor")
	var carried: AbilityDefinition = player.loadout.get_abilities()[0].definition
	arena.free()
	await frames(2)
	await _load_arena()
	run = arena.get_node("Run")
	check("the build is carried up", player.loadout.get_abilities().size() == 1 and player.loadout.get_abilities()[0].definition == carried
		and player.experience.level == 7 and player.experience.current_xp == 3,
		"%d abilities, level %d" % [player.loadout.get_abilities().size(), player.experience.level])
	check("the floor starts in its core room", run.phase == RunDirector.Phase.CORE_ROOM)
	var warden: BigEnemy = get_tree().get_first_node_in_group(RunDirector.GUARDIAN_GROUP)
	check("it is this floor's own guardian", warden.display_name.begins_with("Halvard"), warden.display_name)
	check("the guardian is tougher", warden.health.max_health > 9000.0 * 3.0, "%.0f health" % warden.health.max_health)
	var rerolls: int = level_up.rerolls
	await place(arena.get_node("Core").global_position + Vector3(0.0, 0.0, 2.0))
	await frames(10)
	var cards: int = 0
	for count: int in player.loadout.get_all_school_cards().values():
		cards += count
	check("the core gives a card and a reroll, then the raid starts", run.phase == RunDirector.Phase.RAID and level_up.rerolls == rerolls + 1 and cards == 2,
		"%d rerolls, %d cards" % [level_up.rerolls, cards])
	await frames(30)
	check("this floor's own enemies are in from the start", spawner.mix[4] > spawner.mix[0] and spawner.mix[0] > 0.0, "mix %s" % spawner.mix)
	check("the swarm starts thicker", spawner.target_count >= 70, "target %d" % spawner.target_count)

	Ascent.depth = Ascent.get_floor_count()
	var outcomes: Array[int] = []
	run.run_ended.connect(func(outcome: RunDirector.Outcome) -> void: outcomes.append(outcome))
	run.escape()
	check("the way up from the last floor is the escape", outcomes == [RunDirector.Outcome.ESCAPED], "%s" % [outcomes])


## Waits `count` frames with the player kept at `spot`.
func _hold(spot: Vector3, count: int) -> void:
	for n in count:
		player.global_position = spot
		await physics_frame


func _count_type(type_id: int) -> int:
	var total: int = 0
	for index in horde.get_count():
		if horde.agents.type_ids[index] == type_id:
			total += 1
	return total
