extends "res://tests/void_harness.gd"
## Tests the Riftfire Fusion (Fire + Void): the pair that stays open, fire
## that crosses once, the three transformations, Hellgate, Trapdoor and the
## class line.
## Run with: tests/run_all.sh riftfire

const FAR: Vector3 = Vector3(0.0, 0.0, -15.0)

var rule: RiftfireRule:
	get:
		return RiftfireRule.find(player)


func _run_tests() -> void:
	await _test_pair()
	await _test_crossing()
	await _test_round_trip()
	await _test_distant_footsteps()
	await _test_furnace_cell()
	await _test_hellgate()
	await _test_trapdoor()
	await _test_class_line()


func _test_pair() -> void:
	section("The pair")
	await _begin()
	check("a pair opens by itself", rule.pair != null and rule.pair.is_permanent)
	check("near the player, and at the far crowd", RiftSpots.flat_distance(rule.pair.near, player.global_position) < 5.5 and RiftSpots.flat_distance(rule.pair.far, FAR) < 4.0, "%s %s" % [rule.pair.near, rule.pair.far])
	var first: Portal = rule.pair
	var enemies_left: int = first.enemies_left
	first.enemies_left = 7
	await place(OPEN_GROUND + Vector3(9.0, 0.0, 4.0))
	check("it moves with the player", await _wait_for(func() -> bool: return rule.pair != null and rule.pair != first, 200) and RiftSpots.flat_distance(rule.pair.near, player.global_position) < 5.5)
	check("a new place does not mean twenty more enemies", enemies_left == 20 and rule.pair.enemies_left <= 7)
	check("there is only one", Portals.of(self).all.size() == 1)
	var other: Portal = Portals.of(self).open(OPEN_GROUND, FAR, 5.0)
	var third: Portal = Portals.of(self).open(OPEN_GROUND, FAR, 5.0)
	check("it is one of the two pairs", other.is_closed and not third.is_closed and not rule.pair.is_closed)
	player.traits.remove(&"riftfire")
	await frames(3)
	check("without the Fusion it is gone", rule == null and Portals.of(self).all.all(func(portal: Portal) -> bool: return not portal.is_permanent))


func _test_crossing() -> void:
	section("Fire crosses once")
	await _begin()
	var near: Vector3 = rule.pair.near
	var far: Vector3 = rule.pair.far
	var hit: HitInfo = _make_hit(20.0, Schools.School.FIRE)
	FirePatches.light(self, near, 1.0, 1.5, hit)
	await frames(12)
	var patches: FirePatches = FirePatches.find(self)
	check("burning floor burns at the far mouth too", patches.find_near(far, 0.5).size() == 1 and _get_loss_at(far, 3.5) > 0.0)
	await frames(30)
	check("and once only", patches.count() == 2 and rule.crossing.patch_count == 1, "%d burn" % patches.count())
	await frames(80)
	FirePatches.light(self, far, 1.0, 1.0, hit)
	await frames(12)
	check("it goes the other way as well", patches.find_near(near, 0.5).size() == 1)
	await _begin()
	Hits.circle(self, rule.pair.near, 2.0, _make_hit(20.0))
	check("other schools stay here", _get_loss_at(rule.pair.far, 4.0) == 0.0 and rule.crossing.burst_count == 0)
	Hits.circle(self, rule.pair.near, 2.0, hit)
	check("a burst of fire goes off there too", _get_loss_at(rule.pair.far, 4.0) > 0.0 and rule.crossing.burst_count == 1)
	for n in 60:
		Hits.circle(self, rule.pair.near, 2.0, hit)
		await physics_frame
	check("a few times a second at most", rule.crossing.burst_count <= 4, "%d" % rule.crossing.burst_count)
	await frames(30)
	var shot: FireShot = FireShot.new()
	arena.add_child(shot)
	shot.max_distance = 200.0
	shot.burst_radius = 1.0
	shot.fly_over(0.0)
	var bursts: int = rule.crossing.burst_count
	var key: int = shot.get_instance_id()
	shot.launch(player.global_position + Vector3.UP, RiftSpots.flat(rule.pair.near - player.global_position).normalized(), hit)
	check("a fireball passes", await _wait_for(func() -> bool: return rule.pair.trips.has(key), 90))
	await _wait_for(func() -> bool: return _find_all("BoltShot").is_empty(), 200)
	check("and does not come back", rule.crossing.burst_count == bursts)


func _test_round_trip() -> void:
	section("Round Trip")
	await _begin()
	var between: int = _spawn_still(OPEN_GROUND.lerp(FAR, 0.5))
	var lead: int = 0
	TrainingBuild.set_ability(player, &"fireball", 3, 0, 0, true)
	for n in 3:
		check("fireball %d comes home" % (n + 1), await _wait_for(func() -> bool: return not get_tree().get_nodes_in_group(ReturnFlame.GROUP).is_empty(), 300))
		await _wait_for(func() -> bool: return get_tree().get_nodes_in_group(ReturnFlame.GROUP).is_empty(), 300)
		lead += 1
	remove_abilities()
	# The bursts scatter it, so count everybody but the one between.
	check("the far crowd burns", lead == 3 and _get_loss_at(FAR, 40.0) > _loss(between))
	check("and so does who stands between", _loss(between) > 0.0)


func _test_distant_footsteps() -> void:
	section("Distant Footsteps")
	await _begin()
	TrainingBuild.set_ability(player, &"cinder_trail", 3, 0, 0, true)
	var offset: Vector3 = DistantSteps.get_offset(rule.pair)
	Input.action_press("move_right")
	await frames(40)
	Input.action_release("move_right")
	var patches: FirePatches = FirePatches.find(self)
	var here: Array[FirePatch] = patches.find_from(&"cinder_trail").filter(func(patch: FirePatch) -> bool: return patch.position.z > -4.0)
	var there: int = 0
	for patch in here:
		there += int(patches.find_nearest(patch.position + offset, 0.6) != null)
	check("each step burns there too", here.size() >= 3 and there >= here.size() - 1, "%d of %d" % [there, here.size()])
	var loop: PackedVector2Array = PackedVector2Array()
	for n in 10:
		var point: Vector3 = rule.pair.near + _around(n, 10, 2.4)
		loop.append(Vector2(point.x, point.z))
	var before: float = _get_loss_at(rule.pair.far, 4.0)
	player.loadout.get_abilities()[0].call("_close_loop", loop)
	await frames(40)
	check("a loop closed here closes there", _get_loss_at(rule.pair.far, 4.0) > before)
	remove_abilities()


func _test_furnace_cell() -> void:
	section("Furnace Cell")
	await _begin()
	await _hold_crowd(OPEN_GROUND + Vector3(6.0, 0.0, 0.0), 8, 1.5)
	TrainingBuild.set_ability(player, &"rift_prison", 3, 0, 0, true)
	player.loadout.get_abilities()[0].set("_cooldown_left", 0.03)
	check("the prison opens", await _wait_for(func() -> bool: return not _find_all("RiftCell").is_empty(), 60))
	var flames: FurnaceFlames = _find_all("FurnaceFlames")[0]
	check("empty at first", flames.get_count() == 0, "%d in it" % flames.get_count())
	var hit: HitInfo = _make_hit(1.0, Schools.School.FIRE)
	for n in 14:
		Hits.circle(self, flames.global_position, 1.0, hit)
		await frames(11)
	check("fire that enters stays, eight flames at most", flames.get_count() == FurnaceFlames.MOST, "%d" % flames.get_count())
	check("they bounce and burn", flames.bounces > 2 and player.damage_log.get_amount(&"furnace_cell") > 0.0, "%d bounces" % flames.bounces)
	remove_abilities()
	check("until the prison ends", await _wait_for(func() -> bool: return _find_all("FurnaceFlames").is_empty(), 500))


func _test_hellgate() -> void:
	section("Hellgate")
	await _begin()
	await _hold_crowd(OPEN_GROUND + Vector3(0.0, 0.0, -7.0), 10, 2.0)
	for n in 3:
		_use(&"hellgate", 0, 0, 1)
		if n > 0:
			player.loadout.get_abilities()[0].set("_cooldown_left", 0.03)
		check("gate %d opens" % (n + 1), await _wait_for(func() -> bool: return HellgateFall.find(self) != null, 60))
		check("it burns the crowd below", await _wait_for(func() -> bool: return _get_loss_at(OPEN_GROUND + Vector3(0.0, 0.0, -7.0), 4.0) > 0.0, 120))
		var gate: HellgateFall = HellgateFall.find(self)
		var start: float = gate.get_foot().x
		var way: String = ["move_left", "move_right", "move_left"][n]
		Input.action_press(way)
		await frames(40)
		Input.action_release(way)
		var slid: float = gate.get_foot().x - start
		check("it sweeps with the player", slid < -2.0 if way == "move_left" else slid > 2.0, "%.1f m" % slid)
		player.loadout.get_abilities()[0].set("_cooldown_left", 0.0)
		await frames(30)
		check("one at a time", _find_all("HellgateFall").size() == 1)
		player.loadout.get_abilities()[0].set("_cooldown_left", 9.0)
		check("and it ends", await _wait_for(func() -> bool: return _find_all("HellgateFall").is_empty(), 300))
		await place(OPEN_GROUND)


func _test_trapdoor() -> void:
	section("Trapdoor")
	for n in 3:
		await _begin()
		player.skills.equip(PRIMARY, player.ability_pool.find(&"trapdoor"))
		await frames(2)
		var spot: Vector3 = player.skills.get_skill(PRIMARY).call("_find_place", horde)
		for m in 34:
			_spawn_still(spot + RiftSpots.slot(m, 0.33))
		var brute: int = _spawn_brute(spot + Vector3(1.0, 0.0, 0.0))
		horde.agents.speeds[brute] = 0.0
		var brute_serial: int = horde.agents.serials[brute]
		var knight: BigEnemy = _add_boss(spot + Vector3(0.0, 0.0, -1.0))
		knight.get_node("AI").set_physics_process(false)
		await frames(2)
		player.skills.get_skill(PRIMARY).make_ready()
		player.skills.press(PRIMARY)
		var door: Portal = rule.trapdoor
		check("the rift drops flat where the player aims", door != null and door.is_flat and Portals.of(self).all.size() == 1)
		if door == null:
			knight.free()
			continue
		var peak: int = 0
		for tick in 200:
			peak = maxi(peak, _count_flying_near(door.far))
			await physics_frame
		check("light enemies fall, 25 at most", door.passed > 15 and door.passed <= 25, "%d fell" % door.passed)
		check("they rain down on fire", peak > 0 and _count_burning(door.far, 5.0) > 8, "%d burn" % _count_burning(door.far, 5.0))
		check("the heavy one burned on the edge", horde.agents.find(brute_serial) != -1 and _loss(horde.agents.find(brute_serial)) > 0.0 and RiftSpots.flat_distance(horde.agents.positions[horde.agents.find(brute_serial)], spot) < 5.0)
		check("so did the boss", knight.health.get_ratio() < 1.0 and RiftSpots.flat_distance(knight.global_position, spot) < 5.0)
		check("then the pair is back", rule.trapdoor == null and await _wait_for(func() -> bool: return rule.pair != null and not rule.pair.is_flat, 60))
		check("everybody is on the floor", _is_everybody_safe())
		knight.free()


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _begin()
		TrainingBuild.set_class(player, &"hellgate_keeper", tier)
		await frames(3)
		if tier == 1:
			check("Hellgate Keeper carries Trapdoor", player.classes.get_display_name() == "Hellgate Keeper" and player.skills.get_skill(PRIMARY).definition.id == &"trapdoor")
		var spot: Vector3 = player.skills.get_skill(PRIMARY).call("_find_place", horde)
		var brute: int = _spawn_brute(spot)
		horde.agents.speeds[brute] = 0.0
		await _wait_for(func() -> bool: return rule.pair != null, 60)
		player.skills.get_skill(PRIMARY).make_ready()
		player.skills.press(PRIMARY)
		check("tier %d: a gate over the far rift: %s" % [tier, tier == 5], (HellgateFall.find(self) != null) == (tier == 5))
		await _wait_for(func() -> bool: return rule.trapdoor != null, 5)
		var before: float = 0.0
		for tick in 400:
			if rule.trapdoor == null:
				break
			before = _loss(brute)
			await physics_frame
		await frames(1)
		check("tier %d: a pillar as it shuts: %s" % [tier, tier >= 3], (_loss(brute) - before > 45.0) == (tier >= 3), "%.0f damage" % (_loss(brute) - before))
	check("it ends as Lord of the Burning Door", player.classes.get_display_name() == "Lord of the Burning Door")
	await _reset()


## The Fusion, a crowd far off that stays there, and the pair between.
func _begin() -> void:
	player.traits.remove(&"riftfire")
	await _reset()
	for kind: String in ["HellgateFall", "ReturnFlame"]:
		for node in _find_all(kind):
			node.free()
	FirePatches.find(self).all.clear()
	for n in 12:
		_spawn_still(FAR + _around(n, 12, 2.0))
	TrainingBuild.unlock_fusion(player, &"riftfire")
	player.traits.add(&"riftfire")
	await _wait_for(func() -> bool: return rule != null and rule.pair != null, 90)
	await frames(3)


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _loss(index: int) -> float:
	return TOUGH - horde.agents.healths[index]


func _get_loss_at(place: Vector3, radius: float) -> float:
	var total: float = 0.0
	for index in horde.query_circle(place, radius):
		total += _loss(index)
	return total


func _count_flying_near(place: Vector3) -> int:
	var count: int = 0
	for index in horde.query_circle(place, 4.0):
		count += int(horde.bodies.has(index, HordeBodies.Flag.FLYING))
	return count


func _count_burning(place: Vector3, radius: float) -> int:
	var count: int = 0
	for index in horde.query_circle(place, radius):
		count += int(horde.status.burn.is_burning(index))
	return count
