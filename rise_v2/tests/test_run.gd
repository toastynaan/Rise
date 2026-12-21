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
	check("the first minute is thin", spawner.target_count < 30, "target %d" % spawner.target_count)
	run.elapsed = 420.0
	run.time_left = 180.0
	await frames(5)
	check("the swarm peaks with three minutes left", spawner.target_count == 300, "target %d" % spawner.target_count)
	check("late enemies are tougher", horde.health_scale > 1.5, "x%.2f" % horde.health_scale)
	check("the adventurers have arrived", get_tree().get_nodes_in_group(BigEnemy.GROUP).size() >= 2,
		"%d big enemies" % get_tree().get_nodes_in_group(BigEnemy.GROUP).size())


func _test_guardian_and_escape() -> void:
	section("Guardian and escape")
	var warden: BigEnemy = arena.get_node("SealWarden")
	var seal: Node3D = arena.get_node("ExitSeal")
	await place(seal.global_position)
	await frames(10)
	check("the sealed way up does not end the run", run.phase == RunDirector.Phase.RAID)

	await place(warden.global_position + Vector3(0.0, 0.0, 10.0))
	await frames(30)
	check("the Warden wakes when the player is near", run.get_objective_text() == "Kill the Seal Warden", run.get_objective_text())
	# The swarm shoves the player about, so look at the whole six seconds.
	var start: Vector3 = warden.global_position
	var furthest: float = 0.0
	var saw_ring: bool = false
	for n in 36:
		await frames(10)
		furthest = maxf(furthest, warden.global_position.distance_to(start))
		for child in arena.get_children():
			if child is ShockwaveRing:
				saw_ring = true
	check("the Warden walks at the player", furthest > 3.0, "moved %.1f m" % furthest)
	check("the Warden slams and sends out a ring", saw_ring)

	var hit: HitInfo = HitInfo.new()
	hit.damage = 100000.0
	warden.take_hit(hit, Vector3.FORWARD)
	await frames(5)
	check("killing the Warden opens the way up", run.is_exit_open())
	check("the Warden drops experience", orbs.get_count() > 0)


func _test_breach() -> void:
	section("Core breach")
	run.time_left = 0.5
	await frames(60)
	check("the core breaks when the clock runs out", run.phase == RunDirector.Phase.BREACH)
	check("the adventurers teleport out", get_tree().get_nodes_in_group(BigEnemy.GROUP).is_empty())
	await frames(30)
	check("every limit comes off", spawner.target_count >= 600 and horde.speed_scale > 1.0,
		"target %d, speed x%.2f" % [spawner.target_count, horde.speed_scale])

	var outcomes: Array[int] = []
	run.run_ended.connect(func(outcome: RunDirector.Outcome) -> void: outcomes.append(outcome))
	await place(arena.get_node("ExitSeal").global_position)
	await frames(10)
	check("escape is still possible during the collapse", outcomes == [RunDirector.Outcome.ESCAPED], str(outcomes))
