extends "res://tests/test_harness.gd"
## Tests what happens to living bodies: limbs, crawling, throws, walls.
## Run with: tests/run_all.sh bodies

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)


func _run_tests() -> void:
	await _test_limbs()
	await _test_throws()


func _test_limbs() -> void:
	section("Limbs")
	await place(OPEN_GROUND)
	horde.spawn(0, Vector3(9.0, 0.0, 3.0))
	horde.agents.healths[0] = 100.0
	horde.agents.max_healths[0] = 100.0
	var cut: HitInfo = HitInfo.new()
	cut.kind = HitInfo.Kind.CUT
	cut.damage = 35.0
	horde.damage_agent(0, cut, Vector3.RIGHT)
	check("a cut under 70% takes an arm", horde.bodies.has(0, HordeBodies.Flag.MAIMED) and not horde.bodies.has(0, HordeBodies.Flag.FELLED))
	check("a maimed enemy hits half as hard", is_equal_approx(horde.agents.attack_scales[0], 0.5))
	cut.damage = 20.0
	horde.damage_agent(0, cut, Vector3.RIGHT)
	horde.damage_agent(0, cut, Vector3.RIGHT)
	check("a cut under 40% takes a leg", horde.bodies.has(0, HordeBodies.Flag.FELLED) and is_equal_approx(horde.agents.move_scales[0], HordeBodies.CRAWL_SPEED))
	await frames(620)
	check("a crawling enemy dies after ten seconds", horde.get_count() == 0)
	horde.spawn(1, Vector3(9.0, 0.0, 3.0))
	horde.agents.healths[0] = 10.0
	cut.damage = 1.0
	horde.damage_agent(0, cut, Vector3.RIGHT)
	check("a Brute keeps its limbs", horde.agents.missing[0] & ((1 << MannequinSpec.PART_COUNT) - 1) == 0)
	# A new enemy can only be found by an area hit after one step.
	await frames(2)
	await clear_horde()


func _test_throws() -> void:
	section("Throws")
	await place(OPEN_GROUND)
	var body: int = spawn_tough(Vector3(-6.0, 0.0, -6.0))
	horde.bodies.throw(body, Vector3(-8.0, 6.0, 0.0), 10.0)
	await frames(10)
	check("a thrown enemy leaves the floor", horde.get_agent_position(0).y > 0.4, "%.1f m up" % horde.get_agent_position(0).y)
	await frames(35)
	check("it lands, is hurt and lies down", is_equal_approx(TOUGH - horde.get_agent_health(0), 10.0) and horde.bodies.has(0, HordeBodies.Flag.DOWN), "lost %.0f" % (TOUGH - horde.get_agent_health(0)))
	await frames(100)
	check("it gets up again", not horde.bodies.has(0, HordeBodies.Flag.DOWN) and horde.agents.tilts[0] < 0.3)
	await clear_horde()

	body = spawn_tough(Vector3(-41.0, 0.0, 0.0))
	horde.bodies.throw(body, Vector3(-16.0, 4.0, 0.0), 10.0)
	await frames(50)
	check("a wall hurts it a second time", is_equal_approx(TOUGH - horde.get_agent_health(0), 20.0), "lost %.0f" % (TOUGH - horde.get_agent_health(0)))
	await clear_horde()

	body = spawn_tough(Vector3(0.0, 0.0, -8.0))
	horde.bodies.hang(body, 3.0, 1.0, 10.0)
	await frames(50)
	check("a hanging enemy floats", horde.get_agent_position(0).y > 2.0)
	await frames(60)
	check("and drops when let go", horde.get_agent_position(0).y < 0.1 and is_equal_approx(TOUGH - horde.get_agent_health(0), 10.0))
	await clear_horde()
	body = spawn_tough(Vector3(0.0, 0.0, -8.0))
	horde.bodies.hold(body, 1.0)
	await frames(5)
	var held_at: Vector3 = horde.get_agent_position(0)
	await frames(45)
	check("a held enemy stays put", horde.get_agent_position(0).distance_to(held_at) < 0.1)
	await clear_horde()
