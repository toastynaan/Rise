extends "res://tests/void_harness.gd"
## Tests the Terminal Velocity Fusion (Void + Force): bodies that fall on
## through the floor, the three transformations, Bottomless Pillar, The
## Bottom Falls Out and the class line.
## Run with: tests/run_all.sh terminal_velocity

const SPOT: Vector3 = Vector3(0.0, 0.0, -3.0)
const _MINE: Array[String] = ["FallingPillar", "BentSpace", "EndlessFall", "FlyingSlab", "HoldingHole"]

var rule: TerminalVelocityRule:
	get:
		return TerminalVelocityRule.find(player)


func _run_tests() -> void:
	await _test_rule()
	await _test_limits()
	await _test_near_walls()
	await _test_cannon_mouth()
	await _test_bent_space()
	await _test_vise()
	await _test_pillar()
	await _test_skill()
	await _test_nobody_falls()
	await _test_class_line()


func _test_rule() -> void:
	section("A thrown body falls three times")
	await _start()
	var brute: int = _spawn_brute(OPEN_GROUND + Vector3(8.0, 0.0, 0.0))
	horde.agents.speeds[brute] = 0.0
	for again in 3:
		rule.drop_count = 0
		rule.finished_count = 0
		var before: float = _loss(brute)
		var index: int = _spawn_still(SPOT)
		var serial: int = horde.agents.serials[index]
		horde.bodies.force.throw(index, Vector3(-5.0, 5.0, 0.0), 10.0, &"test")
		var highest: Array[float] = [0.0]
		check("throw %d ends" % (again + 1), await _wait_for(func() -> bool:
			var at: int = horde.agents.find(serial)
			if at != -1 and rule.drop_count > 0:
				highest[0] = maxf(highest[0], horde.agents.positions[at].y)
			return rule.finished_count == 1, 300))
		check("after three falls", rule.drop_count == 3, "%d" % rule.drop_count)
		check("each from 6 m up", highest[0] > 5.0, "%.1f m" % highest[0])
		index = horde.agents.find(serial)
		check("beside the brute, on its back", RiftSpots.flat_distance(horde.agents.positions[index], horde.agents.positions[brute]) < 2.5 and horde.bodies.has(index, HordeBodies.Flag.DOWN))
		# 15 + 22.5 + 33.75
		check("each half as hard again", absf(_loss(brute) - before - 71.0) < 15.0, "%.0f damage" % (_loss(brute) - before))
		check("it stands on open floor", _is_everybody_safe())
		horde.take_out(index)
		await frames(3)
		brute = _find_brute()


func _test_limits() -> void:
	section("Its limits")
	await _start()
	var brute: int = _spawn_brute(OPEN_GROUND + Vector3(8.0, 0.0, 0.0))
	horde.agents.speeds[brute] = 0.0
	for n in 40:
		_spawn_still(SPOT + _around(n, 40, 4.0))
	for index in range(1, 41):
		horde.bodies.force.throw(index, Vector3(0.0, 6.0, 0.0), 5.0, &"test")
	var most: int = 0
	for n in 240:
		most = maxi(most, rule.count_falling())
		await physics_frame
	check("12 bodies at once", most <= 12 and most >= 10, "%d" % most)
	check("nobody is lost", horde.get_count() == 41 and _is_everybody_safe())
	await _start()
	brute = _spawn_brute(SPOT)
	var other: int = _spawn_brute(OPEN_GROUND + Vector3(8.0, 0.0, 0.0))
	horde.agents.speeds[brute] = 0.0
	horde.agents.speeds[other] = 0.0
	horde.agents.healths[other] += 1000.0
	horde.bodies.force.lob(brute, SPOT + Vector3(3.0, 0.0, 0.0), 8.0, 1.0, &"test")
	await _wait_for(func() -> bool: return rule.finished_count == 1, 200)
	check("an armored body falls once more", rule.drop_count == 1, "%d" % rule.drop_count)
	await _start()
	var knight: BigEnemy = _add_boss(OPEN_GROUND + Vector3(0.0, 0.0, -9.0))
	knight.get_node("AI").set_physics_process(false)
	var body: int = _spawn_still(SPOT)
	await frames(2)
	var health: float = knight.health.get_current_health()
	horde.bodies.force.throw(body, Vector3(4.0, 5.0, 0.0), 10.0, &"test")
	await _wait_for(func() -> bool: return rule.finished_count == 1, 300)
	check("it falls on a boss", knight.health.get_current_health() < health - 50.0, "%.0f damage" % (health - knight.health.get_current_health()))
	knight.queue_free()
	player.traits.remove(&"terminal_velocity")
	await frames(3)
	check("without the Fusion the rule is gone", horde.bodies.force.falls == null and rule == null)


func _test_near_walls() -> void:
	section("Close to walls")
	await _start()
	var is_safe: bool = true
	for spot: Vector3 in [Vector3(-16.0, 0.0, -14.0), Vector3(16.0, 0.0, 15.0), Vector3(-20.0, 0.0, 5.0)]:
		spot = RiftSpots.find_open(horde, spot, 6.0)
		if not spot.is_finite():
			continue
		await clear_horde()
		await place(spot)
		for n in 24:
			var at: Vector3 = spot + _around(n, 24, 2.0 + n % 4)
			if horde.nav.is_walkable_at(at):
				_spawn_still(at)
		for index in horde.get_count():
			var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, index)
			horde.bodies.force.throw(index, way * 16.0 + Vector3.UP * 4.0, 5.0, &"test")
		for n in 220:
			await physics_frame
			if n % 20 == 0:
				is_safe = is_safe and _is_everybody_safe()
		is_safe = is_safe and _is_everybody_safe()
	check("everybody stays on open floor", is_safe)


func _test_cannon_mouth() -> void:
	section("Cannon Mouth")
	await _start()
	for n in 30:
		_spawn_still(Vector3(0.0, 0.0, -14.0) + _around(n, 30, 1.0 + n % 3))
	var ability: Ability = _take(&"rift_portal", 3, 0, 1)
	for again in 3:
		check("portal %d opens" % (again + 1), await _wait_for(func() -> bool: return not Portals.of(player).all.is_empty(), 900))
		var portal: Portal = Portals.of(player).all[0]
		var thrown: int = horde.bodies.force.thrown_count
		var flew: Array[int] = [0]
		var count: Callable = func(_portal: Portal, index: int) -> void:
			flew[0] += int(horde.bodies.has(index, HordeBodies.Flag.FLYING) and Vector2(horde.agents.knock_x[index], horde.agents.knock_z[index]).length() > 15.0)
		Portals.of(player).enemy_passed.connect(count)
		for n in 6:
			var index: int = spawn_tough(portal.near + Vector3(0.2 * n - 0.5, 0.0, 0.0))
			horde.agents.speeds[index] = 0.0
		await _wait_for(func() -> bool: return portal.passed >= 8, 200)
		check("who goes in flies out at full speed", portal.passed >= 3 and flew[0] >= portal.passed * 0.7 and horde.bodies.force.thrown_count - thrown >= flew[0], "%d of %d" % [flew[0], portal.passed])
		Portals.of(player).enemy_passed.disconnect(count)
		Portals.of(player).close_all()
		await frames(120)
		check("everybody lands on open floor", _is_everybody_safe())
		ability.set("_cooldown_left", 0.03)


func _test_bent_space() -> void:
	section("Bent Space")
	await _start()
	var brute: int = _spawn_brute(OPEN_GROUND + Vector3(12.0, 0.0, 0.0))
	horde.agents.speeds[brute] = 0.0
	for n in 10:
		_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -9.0) + _around(n, 10, 1.0))
	var well: Ability = _take(&"gravity_well", 3, 0, 1)
	for again in 3:
		check("a point opens", await _wait_for(func() -> bool: return _find_all("BentSpace").size() == 1, 900))
		var point: BentSpace = _find_all("BentSpace")[0] as BentSpace
		well.set("_cooldown_left", 9.0)
		check("it is no well", get_tree().get_nodes_in_group(WellField.GROUP).is_empty())
		brute = _find_brute()
		var before: float = _loss(brute)
		var bolt: BoltShot = BoltShot.new()
		arena.add_child(bolt)
		var hit: HitInfo = _make_hit(50.0)
		bolt.launch(OPEN_GROUND + Vector3(-1.5, 1.1, 0.0), Vector3.FORWARD, hit)
		await _wait_for(func() -> bool: return _loss(_find_brute()) >= before + 50.0, 150)
		check("shot %d is bent to the brute" % (again + 1), _loss(_find_brute()) >= before + 50.0)
		var body: int = _spawn_still(point.global_position + Vector3(-2.0, 0.0, 1.0))
		var serial: int = horde.agents.serials[body]
		player.traits.remove(&"terminal_velocity")
		await frames(3)
		before = _loss(_find_brute())
		horde.bodies.force.throw(body, Vector3(1.0, 6.0, -1.0), 20.0, &"test")
		await _wait_for(func() -> bool: return _loss(_find_brute()) >= before + 20.0, 150)
		check("and so is a body, which lands harder", absf(_loss(_find_brute()) - before - 26.0) < 1.0, "%.0f damage" % (_loss(_find_brute()) - before))
		player.traits.add(&"terminal_velocity")
		# It would stand in the way of the next shot.
		body = horde.agents.find(serial)
		if body != -1:
			horde.take_out(body)
		check("the point closes", await _wait_for(func() -> bool: return _find_all("BentSpace").is_empty(), 500))
		check("nobody is left in the air", _is_everybody_safe())
		well.set("_cooldown_left", 0.03)


func _test_vise() -> void:
	section("Vise")
	await _start()
	var light: int = _spawn_still(SPOT)
	var brute: int = _spawn_brute(SPOT + Vector3(6.0, 0.0, 0.0))
	horde.agents.speeds[brute] = 0.0
	await frames(2)
	for again in 3:
		var before: float = _loss(light)
		_fire_vise(SPOT + Vector3(0.0, 1.1, 4.0))
		await frames(20)
		check("bolt %d crushes a light target where it stands" % (again + 1), absf(_loss(light) - before - 24.0) < 0.5 and RiftSpots.flat_distance(horde.agents.positions[light], SPOT) < 0.5, "%.0f damage" % (_loss(light) - before))
	var before_brute: float = _loss(brute)
	_fire_vise(SPOT + Vector3(6.0, 1.1, 4.0))
	await frames(20)
	check("a brute takes both pushes", absf(_loss(brute) - before_brute - 20.0) < 0.5, "%.0f damage" % (_loss(brute) - before_brute))
	var knight: BigEnemy = _add_boss(OPEN_GROUND + Vector3(0.0, 0.0, -12.0))
	knight.get_node("AI").set_physics_process(false)
	await frames(2)
	var health: float = knight.health.get_current_health()
	_fire_vise(knight.global_position + Vector3(0.0, 1.1, 4.0))
	await frames(20)
	check("and so does a boss", absf(health - knight.health.get_current_health() - 30.0) < 11.0, "%.0f damage" % (health - knight.health.get_current_health()))
	knight.queue_free()
	await _start()
	_spawn_still(SPOT)
	_take(&"psychic_bolt", 3, 0, 1)
	check("Psychic Bolt fires such bolts", await _wait_for(func() -> bool: return _find_all("ForceBolt").any(func(node: Node) -> bool: return (node as ForceBolt).is_vise), 200))


func _test_pillar() -> void:
	section("Bottomless Pillar")
	await _start()
	for n in 40:
		_spawn_still(OPEN_GROUND + _around(n, 4, 8.0) + _around(n, 10, 1.2))
	var ability: Ability = _take(&"bottomless_pillar", 0, 0, 0)
	for again in 3:
		check("pillar %d comes" % (again + 1), await _wait_for(func() -> bool: return _find_all("FallingPillar").size() == 1, 900))
		ability.set("_cooldown_left", 30.0)
		var pillar: FallingPillar = _find_all("FallingPillar")[0] as FallingPillar
		var falls: int = pillar.falls
		var before: float = _sum_losses()
		check("it falls and shatters", await _wait_for(func() -> bool: return pillar.landings == falls + 1, 600), "%d landings" % pillar.landings)
		check("enemies are hurt", _sum_losses() - before > 500.0, "%.0f damage" % (_sum_losses() - before))
		check("it is gone", await _wait_for(func() -> bool: return _find_all("FallingPillar").is_empty(), 150))
		await frames(60)
		check("nobody went with it", _is_everybody_safe())
		ability.set("_cooldown_left", 0.03)
	await _start()
	player.traits.remove(&"terminal_velocity")
	var brute: int = _spawn_brute(SPOT)
	horde.agents.speeds[brute] = 0.0
	ability = _take(&"bottomless_pillar", 0, 0, 1)
	await _wait_for(func() -> bool: return _find_all("FallingPillar").size() == 1, 60)
	ability.set("_cooldown_left", 30.0)
	await _wait_for(func() -> bool: return _find_all("FallingPillar").is_empty(), 600)
	# 24 and 31.
	check("a brute is hit twice at most", _loss(brute) > 24.0 and _loss(brute) < 75.0, "%.0f damage" % _loss(brute))


func _test_skill() -> void:
	section("The Bottom Falls Out")
	await _start()
	TrainingBuild.set_class(player, &"singularity_mage", 1)
	await frames(5)
	check("Singularity Mage carries it", player.skills.get_skill(PRIMARY).definition.id == &"the_bottom_falls_out")
	for again in 3:
		await clear_horde()
		var aim: Vector3 = SkillAim.get_ground_point(player, 20.0)
		var ahead: Vector3 = SkillAim.get_flat_direction(player)
		for n in 40:
			_spawn_still(aim + _around(n, 40, 0.5 + 0.6 * (n % 5)))
		var brute: int = _spawn_brute(aim + Vector3(0.5, 0.0, 0.0))
		horde.agents.speeds[brute] = 0.0
		await frames(2)
		_press()
		await frames(50)
		check("press %d: 25 light enemies fall" % (again + 1), horde.get_count() == 16, "%d left" % horde.get_count())
		# The class may bring a Rift Portal of its own.
		var holes: Array[Portal] = Portals.of(player).all.filter(func(portal: Portal) -> bool: return portal.source == &"the_bottom_falls_out")
		check("the hole is a portal nobody walks through", holes.size() == 1 and holes[0].passed == 0)
		var fall: EndlessFall = _find_all("EndlessFall")[0] as EndlessFall
		# Looked at right after each leaves: they soon hit something.
		var seen: Dictionary = {}
		check("all of them come back", await _wait_for(func() -> bool:
			for serial in fall.fired:
				var index: int = horde.agents.find(serial)
				if index != -1 and not seen.has(serial):
					var speed: Vector3 = Vector3(horde.agents.knock_x[index], 0.0, horde.agents.knock_z[index])
					seen[serial] = speed.normalized().dot(ahead) > 0.8 and speed.length() > 15.0
			return fall.fired.size() == 25, 100), "%d" % fall.fired.size())
		var along: int = seen.values().count(true)
		check("fast, the way the camera looks", along >= 15, "%d" % along)
		# Those they mow down are thrown by Force and may fall.
		var fired: Array[int] = fall.fired
		var again_count: Array[int] = [0]
		await _wait_for(func() -> bool:
			for serial in fired:
				again_count[0] += int(rule.is_falling(serial))
			return false, 100)
		check("they do not fall again", again_count[0] == 0, "%d" % again_count[0])
		check("everybody stands on open floor", _is_everybody_safe())
		check("nobody is held back", rift.held_count == 0)


func _test_nobody_falls() -> void:
	section("If nobody falls")
	await _start()
	TrainingBuild.set_class(player, &"singularity_mage", 1)
	await frames(5)
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var brute: int = _spawn_brute(player.global_position + ahead * 7.0 + ahead.cross(Vector3.UP) * 1.5)
	horde.agents.speeds[brute] = 0.0
	_press()
	await frames(100)
	check("a slab of stone is fired", _loss(brute) > 50.0, "%.0f damage" % _loss(brute))
	await frames(60)
	check("and breaks", _find_all("FlyingSlab").is_empty())
	_hold_crowd(SkillAim.get_ground_point(player, 20.0), 20, 2.0)
	await frames(3)
	_press()
	await frames(40)
	for fall in _find_all("EndlessFall"):
		fall.free()
	await frames(10)
	check("cut short, it puts them all back", rift.held_count == 0 and horde.get_count() == 21 and _is_everybody_safe(), "%d" % horde.get_count())


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _start()
		TrainingBuild.set_class(player, &"singularity_mage", tier)
		await frames(5)
		for index in 40:
			_spawn_still(SkillAim.get_ground_point(player, 20.0) + _around(index, 40, 0.5 + 0.8 * (index % 5)))
		await frames(2)
		var falls: Dictionary = {}
		var holes: Array[int] = [0]
		_press()
		await _wait_for(func() -> bool:
			for node in _find_all("EndlessFall"):
				falls[node.get_instance_id()] = true
			holes[0] = maxi(holes[0], _find_all("HoldingHole").size())
			return false, 260)
		check("tier %d: the floor opens %d times" % [tier, 2 if tier >= 3 else 1], falls.size() == (2 if tier >= 3 else 1), "%d" % falls.size())
		check("tier %d: a black hole: %s" % [tier, tier == 5], (holes[0] > 0) == (tier == 5))
		await frames(60)
		check("tier %d: everybody is safe" % tier, _is_everybody_safe() and rift.held_count == 0)
	check("it ends as Point of No Return", player.classes.get_display_name() == "Point of No Return")
	await _start()


func _start() -> void:
	for kind in _MINE:
		for node in _find_all(kind):
			node.free()
	await _reset()
	TrainingBuild.unlock_fusion(player, &"terminal_velocity")
	player.traits.add(&"terminal_velocity")
	await frames(4)
	rule.drop_count = 0
	rule.finished_count = 0


func _take(id: StringName, tier: int, form: int, rank: int) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, tier, form, rank, true)
	ability.set("_cooldown_left", 0.03)
	return ability


func _press() -> void:
	player.skills.get_skill(PRIMARY).make_ready()
	player.skills.press(PRIMARY)


func _fire_vise(from: Vector3) -> void:
	var bolt: ForceBolt = ForceBolt.new()
	bolt.is_vise = true
	arena.add_child(bolt)
	var hit: HitInfo = _make_hit(10.0, Schools.School.FORCE)
	hit.force = 10.0
	hit.throws = true
	bolt.launch(from, Vector3.FORWARD, hit)


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _find_brute() -> int:
	for index in horde.get_count():
		if horde.is_agent_heavy(index):
			return index
	return -1


func _loss(index: int) -> float:
	return horde.agents.max_healths[index] - horde.agents.healths[index]


func _sum_losses() -> float:
	var sum: float = 0.0
	for index in horde.get_count():
		sum += _loss(index)
	return sum
