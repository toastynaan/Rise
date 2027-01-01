extends "res://tests/void_harness.gd"
## Tests the Frozen Dimension Fusion (Frost + Void): bodies that leave the
## world and fall back, the three transformations, The Inverted Hall and the
## class line. Step Outside has its own file, test_world_stop.gd.
## Run with: tests/run_all.sh frozen_dimension

const SPOT: Vector3 = Vector3(0.0, 0.0, -4.0)

var rule: FrozenDimensionRule:
	get:
		return FrozenDimensionRule.find(player)


func _run_tests() -> void:
	await _test_rule()
	await _test_limits()
	await _test_brittle()
	await _test_oubliette()
	await _test_snow_globe()
	await _test_cold_door()
	await _test_inverted_hall()
	await _test_end()


func _test_rule() -> void:
	section("Out of the world")
	await _begin()
	var warm: int = _spawn_still(SPOT + Vector3(6.0, 0.0, 0.0))
	var index: int = _spawn_still(SPOT)
	var beside: int = _spawn_still(SPOT + Vector3(0.9, 0.0, 0.0))
	await frames(2)
	horde.status.ice.freeze(index, 4.0, true)
	horde.damage_agent(warm, _make_hit(5.0, Schools.School.VOID), Vector3.ZERO)
	horde.damage_agent(index, _make_hit(5.0, Schools.School.BLADE), Vector3.ZERO)
	await frames(3)
	check("one that is not Frozen stays, and so does one that another school hits", rule.gone.count() == 0 and horde.get_count() == 3)
	horde.damage_agent(index, _make_hit(5.0, Schools.School.VOID), Vector3.ZERO)
	await frames(2)
	check("a Void hit takes a Frozen one away", rule.gone.count() == 1 and horde.get_count() == 2)
	await frames(150)
	check("it is gone for three seconds", horde.get_count() == 2)
	check("then it falls", await _wait_for(func() -> bool: return horde.get_count() == 3, 60) and _count_in_air() == 1)
	var before: float = _loss_near(SPOT + Vector3(0.9, 0.0, 0.0))
	check("lands", await _wait_for(func() -> bool: return _count_in_air() == 0 and rule.gone.landed_count == 1, 90))
	check("on its own spot, Frozen", _find_frozen_at(SPOT, 0.8) != -1)
	check("and hurts who stands near", _loss_near(SPOT + Vector3(0.9, 0.0, 0.0)) > before and beside != -1)
	await frames(80)
	check("the freeze lasts a second longer", horde.status.ice.count_frozen() == 0)
	check("everybody is on the floor", _is_everybody_safe())


func _test_limits() -> void:
	section("Limits")
	await _begin()
	for n in 45:
		_spawn_still(SPOT + RiftSpots.slot(n, 0.6))
	var brute: int = _spawn_brute(SPOT + Vector3(0.0, 0.0, 6.0))
	await frames(2)
	for index in horde.get_count():
		horde.status.ice.freeze(index, 5.0, true)
	var hit: HitInfo = _make_hit(1.0, Schools.School.VOID)
	Hits.circle(self, SPOT, 12.0, hit)
	await frames(3)
	check("twenty-five are gone at once at most", rule.gone.count() == GoneBodies.MOST, "%d" % rule.gone.count())
	check("never a heavy one", horde.agents.find(horde.agents.serials[brute]) != -1 and _count_heavy() == 1)
	await _wait_for(func() -> bool: return rule.gone.count() == 0, 260)
	check("all come back", await _wait_for(func() -> bool: return horde.get_count() == 46 and _count_in_air() == 0, 120), "%d" % horde.get_count())
	var taken: int = rule.gone.taken_count
	for index in horde.get_count():
		horde.agents.thaw_ticks[index] = 0
		horde.status.ice.freeze(index, 2.0, true)
	Hits.circle(self, SPOT, 12.0, hit)
	await frames(3)
	check("nobody goes twice within eight seconds", rule.gone.taken_count - taken <= 20, "%d more" % (rule.gone.taken_count - taken))
	player.traits.remove(&"frozen_dimension")
	await frames(3)
	check("without the Fusion everybody is back", rule == null and horde.get_count() == 46 and rift.held_count == 0, "%d" % horde.get_count())


func _test_brittle() -> void:
	section("Onto Brittle ones")
	await _begin()
	var brute: int = _spawn_brute(SPOT + Vector3(7.0, 0.0, 0.0))
	horde.agents.speeds[brute] = 0.0
	var serial: int = horde.agents.serials[brute]
	var index: int = _spawn_still(SPOT)
	await frames(2)
	rule.gone.take(index, 0.3)
	horde.status.ice.make_brittle(horde.agents.find(serial), 4.0)
	await _wait_for(func() -> bool: return rule.gone.landed_count == 1, 200)
	check("a body falls on the Brittle one", _loss(horde.agents.find(serial)) > 0.0)
	var knight: BigEnemy = _add_boss(SPOT + Vector3(-6.0, 0.0, 0.0))
	knight.get_node("AI").set_physics_process(false)
	await frames(2)
	horde.status.ice.make_boss_brittle(knight, 4.0)
	index = _spawn_still(SPOT + Vector3(-3.0, 0.0, 0.0))
	await frames(1)
	rule.gone.take(index, 0.3)
	await _wait_for(func() -> bool: return rule.gone.landed_count == 2, 200)
	check("or on a boss", knight.health.get_ratio() < 1.0)
	knight.free()


func _test_oubliette() -> void:
	section("Oubliette")
	for n in 3:
		await _begin()
		var brute: int = _spawn_brute(SPOT)
		horde.agents.speeds[brute] = 0.0
		horde.agents.healths[brute] = TOUGH * 3.0
		horde.agents.max_healths[brute] = TOUGH * 3.0
		var serial: int = horde.agents.serials[brute]
		for m in 16:
			_spawn_still(SPOT + _around(m, 16, 2.6))
		await frames(2)
		_take(&"ice_prison")
		check("twelve sink", await _wait_for(func() -> bool: return rule.gone.count() == 12, 60) and await _wait_for(func() -> bool: return rule.gone.all.size() == 12, 60), "%d" % rule.gone.count())
		player.loadout.get_abilities()[0].set("_cooldown_left", 99.0)
		var before: float = _loss(horde.agents.find(serial))
		await _wait_for(func() -> bool: return rule.gone.landed_count >= 3, 200)
		var first: int = rule.gone.landed_count
		await frames(60)
		var second: int = rule.gone.landed_count - first
		check("and fall one at a time, four a second", second >= 3 and second <= 5, "%d in a second" % second)
		await _wait_for(func() -> bool: return rule.gone.landed_count >= 12, 260)
		check("all on the prisoner", rule.gone.landed_count == 12 and _loss(horde.agents.find(serial)) > before + 12 * 20.0, "%.0f damage" % (_loss(horde.agents.find(serial)) - before))


func _test_snow_globe() -> void:
	section("Snow Globe")
	for n in 3:
		await _begin()
		for m in 26:
			_spawn_still(SPOT + RiftSpots.slot(m, 0.6))
		await frames(2)
		_take(&"spatial_collapse")
		check("a ball of ice shuts", await _wait_for(func() -> bool: return not _find_all("SnowGlobe").is_empty(), 90))
		player.loadout.get_abilities()[0].set("_cooldown_left", 99.0)
		var globe: SnowGlobe = _find_all("SnowGlobe")[0]
		var center: Vector3 = globe.global_position
		check("around twenty at most", globe.prisoners.size() <= 20 and globe.prisoners.size() >= 15, "%d" % globe.prisoners.size())
		var inside: Array[int] = globe.prisoners.duplicate()
		for serial in inside:
			horde.agents.speeds[horde.agents.find(serial)] = 5.0
		await frames(120)
		check("nobody leaves it", inside.all(func(serial: int) -> bool: return RiftSpots.flat_distance(horde.agents.positions[horde.agents.find(serial)], center) <= globe.radius))
		check("nobody else is in it", _count_at(center, globe.radius - 0.3) == inside.size(), "%d" % _count_at(center, globe.radius - 0.3))
		var victim: int = horde.agents.find(inside[0])
		var before: float = _loss(victim)
		Hits.circle(self, center, 2.0, _make_hit(10.0))
		check("an attack enters", _loss(victim) > before)
		var near: int = _spawn_still(center + Vector3(globe.radius + 1.5, 0.0, 0.0))
		var near_serial: int = horde.agents.serials[near]
		check("it breaks after three seconds", await _wait_for(func() -> bool: return _find_all("SnowGlobe").is_empty(), 120))
		await frames(2)
		check("and the snow freezes who stands near", horde.status.ice.is_frozen(horde.agents.find(near_serial)))


func _test_cold_door() -> void:
	section("Cold Door")
	await _begin()
	for n in 10:
		_spawn_still(Vector3(0.0, 0.0, -14.0) + _around(n, 10, 1.6))
	for n in 14:
		spawn_tough(OPEN_GROUND + Vector3(n % 5 - 2.0, 0.0, -7.0 - n / 5))
	_take(&"rift_portal")
	var portals: Portals = Portals.of(self)
	check("a portal opens, upright", await _wait_for(func() -> bool: return not portals.all.is_empty(), 90) and portals.all[0].height == 0.0)
	var portal: Portal = portals.all[0]
	check("somebody goes through", await _wait_for(func() -> bool: return portal.passed >= 3, 300), "%d" % portal.passed)
	await frames(2)
	check("and steps out Frozen", horde.status.ice.find_frozen_near(portal.far, 6.0).size() >= 2, "%d" % horde.status.ice.find_frozen_near(portal.far, 6.0).size())


func _test_inverted_hall() -> void:
	section("The Inverted Hall")
	for n in 3:
		await _begin()
		var brute: int = _spawn_brute(SPOT + Vector3(2.0, 0.0, 0.0))
		horde.agents.speeds[brute] = 0.0
		var serial: int = horde.agents.serials[brute]
		for m in 10:
			_spawn_still(SPOT + _around(m, 10, 2.0))
		await frames(2)
		_use(&"inverted_hall", 0, 0, 1)
		check("the hall opens", await _wait_for(func() -> bool: return not _find_all("UpsideHall").is_empty(), 60))
		var hall: UpsideHall = _find_all("UpsideHall")[0]
		player.loadout.get_abilities()[0].set("_cooldown_left", 99.0)
		await _wait_for(func() -> bool: return hall.dropped >= 4, 200)
		check("the icicles come one after another", hall.dropped < 7)
		await _wait_for(func() -> bool: return hall.dropped >= 10, 300)
		await frames(50)
		check("ten in all, and the tough one is struck", hall.dropped == 10 and _loss(horde.agents.find(serial)) > 40.0, "%.0f damage" % _loss(horde.agents.find(serial)))
		check("it closes", await _wait_for(func() -> bool: return _find_all("UpsideHall").is_empty(), 200))


func _test_end() -> void:
	section("Leaving")
	await _begin()
	for n in 6:
		_spawn_still(SPOT + _around(n, 6, 1.5))
	await frames(2)
	for n in 6:
		rule.gone.take(n, 9.0)
	await frames(2)
	check("six are gone", rule.gone.count() == 6 and horde.get_count() == 0, "%d" % rule.gone.count())
	rule.queue_free()
	await frames(3)
	check("they are not lost with the rule", horde.get_count() == 6)
	await _reset()


## The Fusion, on an empty floor.
func _begin() -> void:
	player.traits.remove(&"frozen_dimension")
	await frames(2)
	await _reset()
	for kind: String in ["SnowGlobe", "UpsideHall", "IcePrison"]:
		for node in _find_all(kind):
			node.free()
	TrainingBuild.unlock_fusion(player, &"frozen_dimension")
	player.traits.add(&"frozen_dimension")
	await _wait_for(func() -> bool: return rule != null and rule.gone != null, 60)


func _take(id: StringName) -> void:
	TrainingBuild.set_ability(player, id, 3, 0, 1, true)
	player.loadout.get_abilities()[0].set("_cooldown_left", 0.03)


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _loss(index: int) -> float:
	return TOUGH - horde.agents.healths[index]


func _loss_near(place: Vector3) -> float:
	var total: float = 0.0
	for index in horde.query_circle(place, 0.5):
		total += _loss(index)
	return total


func _count_in_air() -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(horde.agents.body_flags[index] & HordeSteering.IN_AIR != 0)
	return count


func _count_heavy() -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(horde.is_agent_heavy(index))
	return count


func _find_frozen_at(place: Vector3, radius: float) -> int:
	for index in horde.query_circle(place, radius):
		if horde.status.ice.is_frozen(index):
			return index
	return -1
