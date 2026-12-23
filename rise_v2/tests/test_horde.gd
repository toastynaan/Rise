extends "res://tests/test_harness.gd"
## Tests the swarm: spawning, chasing, walls, climbing, damage and contact.
## Run with: tests/run_all.sh horde


func _run_tests() -> void:
	await _test_spawn_and_chase()
	await _test_walls()
	await _test_climbing()
	await _test_damage()
	await _test_contact()


func _test_spawn_and_chase() -> void:
	section("Spawn and chase")
	await place(Vector3(0.0, 0.0, 3.0))
	spawner.target_count = 80
	await frames(120)
	check("spawner reaches its target", horde.get_count() == 80, "count=%d" % horde.get_count())
	var before: float = get_mean_distance()
	await frames(180)
	var after: float = get_mean_distance()
	check("enemies close in on the player", after < before - 5.0, "%.1f m -> %.1f m" % [before, after])
	info("horde step %.2f ms with %d enemies" % [horde.step_msec, horde.get_count()])


func _test_walls() -> void:
	section("Walls")
	# Stand behind the long wall so the swarm has to path around it.
	# The walk around is 45 to 55 m, so give them time.
	await place(Vector3(-20.0, 0.0, 22.0))
	await frames(1560)
	var inside_walls: int = 0
	for i in horde.get_count():
		if not horde.nav.is_walkable_at(horde.get_agent_position(i)):
			inside_walls += 1
	check("no enemy is inside a wall", inside_walls == 0, "inside=%d" % inside_walls)
	# Some spawn far away and walk for 40 seconds, so wait for arrivals.
	var arrived: int = 0
	for n in 30:
		arrived = 0
		for i in horde.get_count():
			if horde.get_agent_position(i).distance_to(player.global_position) < 9.0:
				arrived += 1
		if arrived >= horde.get_count() * 0.75:
			break
		await frames(60)
	check("enemies path around the wall", arrived >= horde.get_count() * 0.75, "%d of %d arrived" % [arrived, horde.get_count()])


func _test_climbing() -> void:
	section("Climbing")
	await clear_horde()
	await place(Vector3(-3.0, 1.8, -22.5))
	# Left of the platform, where the only way up is to climb its side.
	for n in 6:
		horde.spawn(0, Vector3(-9.0, 0.0, -24.0 + n))
	await frames(300)
	var on_top: int = 0
	for i in horde.get_count():
		if horde.get_agent_position(i).y > 1.5:
			on_top += 1
	check("enemies climb onto the platform", on_top >= 4, "on top=%d of %d" % [on_top, horde.get_count()])


func _test_damage() -> void:
	section("Damage")
	await clear_horde()
	await place(Vector3(0.0, 0.0, 3.0))
	var deaths: Array[DeathInfo] = []
	var on_killed: Callable = func(death: DeathInfo) -> void: deaths.append(death)
	horde.agent_killed.connect(on_killed)
	for n in 10:
		horde.spawn(0, Vector3(30.0 + n * 0.8, 0.0, 30.0))
	horde.spawn(1, Vector3(30.0, 0.0, 32.0))
	await frames(2)

	var hit: HitInfo = HitInfo.new()
	hit.damage = 12.0
	hit.force = 10.0
	var hit_count: int = horde.damage_circle(Vector3(33.0, 0.0, 30.0), 8.0, hit)
	await frames(2)
	horde.agent_killed.disconnect(on_killed)
	check("a blast hits everything in its circle", hit_count == 11, "hit=%d" % hit_count)
	check("crawlers die, the brute survives", horde.get_count() == 1 and deaths.size() == 10,
		"left=%d deaths=%d" % [horde.get_count(), deaths.size()])
	check("a blunt death is thrown away from the blast", deaths[0].velocity.length() > 8.0,
		"speed %.1f" % deaths[0].velocity.length())


func _test_contact() -> void:
	section("Contact")
	await clear_horde()
	await place(Vector3(0.0, 0.0, 3.0))
	health.invulnerable = false
	for n in 4:
		horde.spawn(0, Vector3(1.5 + n * 0.8, 0.0, 3.0))
	await frames(150)
	health.invulnerable = true
	check("enemies that reach the player hurt them", health.get_current_health() < health.max_health,
		"health=%.0f" % health.get_current_health())
