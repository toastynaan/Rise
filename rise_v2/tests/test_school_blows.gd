extends "res://tests/school_slides_harness.gd"
## Tests for the slides of Fire, Blood, Blade and Force, and for all five
## schools at once.
## Run with: tests/run_all.sh school_blows


func _run_tests() -> void:
	silence_abilities()
	remove_abilities()
	await _test_fire()
	await _test_blood()
	await _test_blade()
	await _test_force()
	await _test_all()


func _test_fire() -> void:
	section("Fire")
	await _start([FIRE], 1.0)
	for tick in 30:
		await physics_frame
		_hop()
	_spawn_around(8)
	_hop()
	await frames(30)
	check("hopping does not burst", horde.status.burn.burning.is_empty())
	await clear_horde()
	await _start([FIRE], 1.0)
	await frames(60)
	var flames: int = FirePatches.find(self).find_from(FireSlide.SOURCE).size()
	check("a slide leaves a few flames", flames > 5 and flames < 25, "%d" % flames)
	_spawn_around(8)
	_hop()
	await frames(4)
	check("jumping out of it sets everyone near alight", horde.status.burn.burning.size() == 8)
	player.slide.release()
	await frames(90)
	check("the flames go out", FirePatches.find(self).find_from(FireSlide.SOURCE).is_empty())
	await clear_horde()


func _test_blood() -> void:
	section("Blood")
	var speeds: Array[float] = []
	for schools: Array in [[], [BLOOD]]:
		await _start(schools, 1.0, 15.0)
		_spawn_lane(12, 0.5, 20.0)
		speeds.append(await _get_speed_after_seconds(1.0))
	check("a few enemies in the way give speed", speeds[1] > speeds[0] + 3.0 and speeds[1] <= _feel.blood_top_speed, "%.1f and %.1f m/s after a second" % [speeds[1], speeds[0]])
	await _start([BLOOD], _feel.least_slide_loss)
	_spawn_lane(450, 2.0, 270.0)
	var seconds: float = await _get_seconds_left()
	check("but not for ever, even in a crowd that never ends", seconds < 10.0, "%.1f s" % seconds)


func _test_blade() -> void:
	section("Blade")
	var lost: Array[float] = []
	var moved: Array[float] = []
	for schools: Array in [[], [BLADE]]:
		await _start(schools, 1.0)
		var index: int = spawn_tough(_get_place_ahead(5.0) + Vector3.RIGHT * 0.5)
		horde.agents.speeds[index] = 0.0
		var place: Vector3 = horde.get_agent_position(index)
		await frames(90)
		lost.append(TOUGH - horde.get_agent_health(index))
		moved.append(horde.get_agent_position(index).distance_to(place))
	check("it does not knock aside", moved[1] < 1.0 and moved[0] > 3.0, "%.1f and %.1f m" % [moved[1], moved[0]])
	check("a pass hurts no more than it did", lost[1] > 0.0 and lost[1] < lost[0] * 1.3, "%.0f and %.0f" % [lost[1], lost[0]])


func _test_force() -> void:
	section("Force")
	await _start([FORCE], 1.0)
	var struck: int = spawn_tough(_get_place_ahead(5.0))
	var other: int = spawn_tough(_get_place_ahead(9.0) + Vector3.RIGHT * 0.9)
	var place: Vector3 = horde.get_agent_position(struck)
	await frames(18)
	check("whoever it strikes flies, and is not struck again", _get_schools().is_spared(struck))
	await frames(12)
	check("others in the way go down", horde.agents.body_flags[other] & HordeBodies.Flag.HELPLESS != 0)
	await frames(40)
	var distance: float = horde.get_agent_position(struck).distance_to(place)
	check("they land far away", distance > 8.0, "%.1f m" % distance)


func _test_all() -> void:
	section("All five at once")
	await _start([FROST, FIRE, BLOOD, BLADE, FORCE], _feel.least_slide_loss)
	_spawn_lane(450, 2.0, 270.0)
	var seconds: float = await _get_seconds_left()
	check("a slide still ends", seconds < 11.0, "%.1f s" % seconds)
	check("Blade cuts and Force throws the same body", _is_cut_and_thrown())


func _is_cut_and_thrown() -> bool:
	var hit: HitInfo = HitInfo.new()
	_get_schools().change_blow(hit, 0)
	return hit.kind == HitInfo.Kind.CUT and hit.throws and hit.force > 5.0
