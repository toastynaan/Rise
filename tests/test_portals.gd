extends "res://tests/void_harness.gd"
## Tests portals: who passes, the limits, where everybody ends up, shots and
## thrown bodies, and a crowd of 250.
## Run with: tests/run_all.sh portals

const NEAR: Vector3 = Vector3(0.0, 0.0, -1.0)
const FAR: Vector3 = Vector3(0.0, 0.0, -13.0)


func _run_tests() -> void:
	await _test_limits()
	await _test_enemies()
	await _test_shots()
	await _test_bodies()
	await _test_others()
	await _test_summons()
	await _test_worldgate()
	await _test_no_walls()
	await _test_crowd()


func _open(seconds: float = 10.0) -> Portal:
	return Portals.of(self).open(NEAR, FAR, seconds)


func _test_limits() -> void:
	section("Limits")
	await _reset()
	var portals: Portals = Portals.of(self)
	var first: Portal = _open(60.0)
	check("a portal opens for twelve seconds at most", first != null and first.time_left <= Portal.LONGEST)
	first.is_permanent = true
	var second: Portal = _open()
	await frames(3)
	var third: Portal = _open()
	check("a third closes the oldest that may close", portals.all.size() == 2 and second.is_closed and not first.is_closed and not third.is_closed)
	first.enemies_left = 0
	portals.set("_refill_wait", 0.1)
	await frames(12)
	check("one that stays lets more through after a while", first.enemies_left == 20)
	check("no mouth opens in a closed room", portals.open(NEAR, Vector3(-27.0, 0.0, -24.0), 5.0) == null or not VAULT.has_point(Vector2(portals.all.back().far.x, portals.all.back().far.z)))
	portals.close_all(false)
	check("all are closed", portals.all.is_empty())
	third = _open(0.2)
	check("a portal runs out", await _wait_for(func() -> bool: return third.is_closed, 40))


func _test_enemies() -> void:
	section("Enemies")
	await _reset()
	var portal: Portal = _open()
	portal.enemies_left = 5
	portal.pace = 60.0
	for n in 16:
		spawn_tough(NEAR + Vector3(-0.6 + (n % 4) * 0.4, 0.0, -0.5 - floorf(n / 4.0) * 0.5))
	var brute: int = _spawn_brute(NEAR + Vector3(0.7, 0.0, -0.3))
	check("enemies run into it", await _wait_for(func() -> bool: return portal.passed >= 5, 120))
	await frames(20)
	check("no more than it lets through", portal.passed == 5, "%d passed" % portal.passed)
	check("they stand at the far mouth", _count_at(FAR, 5.0) >= 4, "%d there" % _count_at(FAR, 5.0))
	var corrupted: int = 0
	for index in horde.query_circle(FAR, 5.0):
		corrupted += int(rift.is_corrupted(index))
	check("Corrupted", corrupted >= 4)
	check("a heavy one is only Corrupted", rift.is_corrupted(brute) and horde.get_agent_position(brute).distance_to(FAR) > 7.0)
	check("they walk on to the player", await _wait_for(func() -> bool: return _count_at(player.global_position, 4.0) >= 14, 480), "%d back" % _count_at(player.global_position, 4.0))
	await _reset()
	portal = _open()
	portal.height = Portal.DROP_HEIGHT
	portal.landing = 40.0
	var under: int = spawn_tough(FAR)
	horde.bodies.hold(under, 9.0)
	spawn_tough(NEAR + Vector3(0.0, 0.0, -0.8))
	await _wait_for(func() -> bool: return portal.passed >= 1, 90)
	check("one falls out of the air", horde.bodies.has(1, HordeBodies.Flag.FLYING))
	check("and hurts what it lands on", await _wait_for(func() -> bool: return horde.get_agent_health(under) < TOUGH, 90))
	var knight: BigEnemy = _add_boss(NEAR)
	await frames(3)
	check("a boss is Corrupted by touching it", knight.status.has(Status.Kind.CORRUPTED))
	knight.queue_free()


func _test_shots() -> void:
	section("Shots")
	for id: StringName in [&"severing_slash", &"blade_barrage", &"psychic_bolt", &"fireball", &"soul_shards", &"ice_shards", &"void_orb", &"blood_lance"]:
		await _reset()
		_open()
		await _hold_crowd(FAR, 12, 2.4)
		var tier: int = 0
		if id == &"severing_slash":
			# Only from Legendary on does its edge fly.
			tier = AbilityTier.Tier.LEGENDARY
		_use(id, tier, 0, 1)
		check("%s goes through" % id, await _wait_for(func() -> bool: return player.damage_log.get_amount(id) > 0.0 and _get_loss_at(FAR, 6.0) > 0.0, 420))
	for id: StringName in [&"lightning_bolt", &"chain_lightning"]:
		await _reset()
		_open()
		await _hold_crowd(FAR, 8, 2.0)
		spawn_tough(OPEN_GROUND + Vector3(3.0, 0.0, 0.0))
		_use(id, 0, 0, 1)
		check("%s goes through" % id, await _wait_for(func() -> bool: return _get_loss_at(FAR, 6.0) > 0.0, 420))
	await _reset()
	var portal: Portal = _open()
	portal.shot_copies = 2
	portal.shot_share = 0.6
	await _hold_crowd(FAR, 12, 3.0)
	var bolt: BoltShot = BoltShot.new()
	arena.add_child(bolt)
	bolt.launch(OPEN_GROUND + Vector3(0.0, 1.1, -1.0), Vector3.FORWARD, _make_hit(100.0))
	await _wait_for(func() -> bool: return not portal.trips.is_empty(), 60)
	check("Gunport makes two of one", portal.trips.size() == 2)
	var weak: HitInfo = bolt.get("_hit") if is_instance_valid(bolt) else null
	check("each weaker", weak == null or is_equal_approx(weak.damage, 60.0))


func _test_bodies() -> void:
	section("Thrown bodies")
	await _reset()
	var portal: Portal = _open()
	var index: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -1.5))
	await frames(1)
	horde.bodies.throw(index, Vector3(0.0, 3.0, -14.0), 10.0, &"test")
	check("a thrown body comes out far away", await _wait_for(func() -> bool: return horde.get_agent_position(index).z < -10.0, 60), "%s" % horde.get_agent_position(index))
	check("it does not count as one of the twenty", portal.enemies_left == 20)
	check("and lands", await _wait_for(func() -> bool: return not horde.bodies.has(index, HordeBodies.Flag.FLYING), 120))


func _test_others() -> void:
	section("Player and experience")
	await _reset()
	TrainingBuild.set_class(player, &"riftwalker", 0)
	var portal: Portal = _open()
	await frames(2)
	await place(NEAR)
	await frames(20)
	check("walking into it does nothing", player.global_position.distance_to(NEAR) < 1.5)
	await place(OPEN_GROUND)
	Input.action_press("move_forward")
	await frames(3)
	player.skills.press(MOVEMENT)
	await frames(3)
	check("Rift Step goes through", player.global_position.distance_to(portal.far) < 3.0, "%s" % player.global_position)
	release_all()
	await place(OPEN_GROUND)
	orbs.add(FAR, 5)
	await frames(15)
	var positions: PackedVector3Array = orbs.get("_positions")
	check("experience comes to the player", orbs.get_count() == 0 or positions[0].distance_to(FAR) > 6.0)


func _test_summons() -> void:
	section("Summons")
	await _reset()
	_open()
	await _hold_crowd(FAR, 12, 2.5)
	var warrior: Summon = army.raise_passing(NEAR + Vector3(1.5, 0.0, 1.0), 20.0, &"raise_dead")
	check("one with nobody to fight takes the short way", await _wait_for(func() -> bool: return warrior.position.distance_to(FAR) < 4.0, 300), "%s" % warrior.position)
	army.dismiss(warrior)


func _test_worldgate() -> void:
	section("Worldgate")
	await _reset()
	await _hold_crowd(Vector3(0.0, 0.0, -15.0), 14, 2.5)
	var ability: Ability = _use(&"rift_portal", 5, 0, 1)
	ability.set("_cooldown_left", 30.0)
	ability.set("_gate_wait", 0.01)
	check("the gate opens", await _wait_for(func() -> bool: return Portals.gate != null, 90))
	var gate: Portal = Portals.gate
	if gate == null:
		return
	check("eight meters wide, for sixty", gate.width == 8.0 and gate.enemies_left == 60 and Portals.of(self).all.size() == 1)
	var before: float = _get_loss_at(gate.far, 7.0)
	Hits.circle(self, player.global_position, 6.0, _make_hit(10.0))
	check("a ring reaches the far crowd", _get_loss_at(gate.far, 7.0) > before)
	check("no other may open", Portals.of(self).open(NEAR, FAR, 5.0) == null)
	for n in 70:
		horde.spawn(0, gate.near + gate.near_way * (1.0 + (n % 8) * 0.5) + gate.near_way.cross(Vector3.UP) * (n % 11 - 5) * 0.55)
	check("many run in", await _wait_for(func() -> bool: return gate.passed > 30, 300), "%d passed" % gate.passed)
	await _wait_for(func() -> bool: return gate.is_closed, 420)
	check("it is gone after six seconds", Portals.gate == null)
	await frames(60)
	check("everybody is well", _is_everybody_safe())


func _test_no_walls() -> void:
	section("No Walls")
	await _reset()
	TrainingBuild.set_class(player, &"riftwalker", 5)
	await frames(3)
	var bolt: BoltShot = BoltShot.new()
	arena.add_child(bolt)
	bolt.max_distance = 40.0
	bolt.launch(Vector3(38.0, 1.1, 36.0), Vector3.RIGHT, _make_hit(10.0))
	var id: int = bolt.get_instance_id()
	var crossed: Array[int] = [0]
	var first: Array[float] = [0.0]
	var last: Array[float] = [38.0]
	await _wait_for(func() -> bool:
		var shot: Node3D = instance_from_id(id) as Node3D
		if shot == null:
			return true
		if shot.global_position.x < last[0] - 5.0:
			first[0] = minf(first[0], shot.global_position.x)
			crossed[0] += 1
		last[0] = shot.global_position.x
		return false, 700)
	check("a shot leaves the opposite wall", crossed[0] >= 1, "%d times" % crossed[0])
	check("three times at most", crossed[0] <= 3)
	check("from the wall, not from the air", first[0] < -40.0, "at %.0f" % first[0])


## 250 enemies and doors all the time. Nobody gets stuck.
func _test_crowd() -> void:
	section("A crowd of 250")
	await _reset()
	for n in 250:
		var ring: float = 7.0 + (n % 10) * 1.3
		var spot: Vector3 = RiftSpots.find_open(horde, OPEN_GROUND + _around(n, 250, ring), 5.0)
		if spot.is_finite():
			spawn_tough(spot)
	await frames(5)
	var ability: Ability = _use(&"rift_portal", 4, 1, 35)
	var through: Array[int] = [0]
	Portals.of(self).enemy_passed.connect(func(_portal: Portal, _index: int) -> void: through[0] += 1)
	var is_safe: bool = true
	for n in 24:
		# The Door Shuts would kill most of them. Set again each time, because
		# a level-up card works the values out anew.
		(ability.get("_values") as Dictionary)["snap"] = 0.0
		ability.set("_cooldown_left", minf(ability.get("_cooldown_left"), 0.2) if n % 8 == 0 else 1.0)
		await frames(30)
		is_safe = is_safe and _is_everybody_safe()
	check("many went through", through[0] >= 40, "%d" % through[0])
	check("nobody was ever off the floor, in a wall or cut off", is_safe)
	remove_abilities()
	Portals.of(self).close_all(false)
	var there: Array[int] = [0]
	# A crowd this big shoves a player who stands still into a corner, where
	# it has no room. So the player is held on open ground.
	await _wait_for(func() -> bool:
		player.global_position = OPEN_GROUND
		there[0] = _count_at(player.global_position, 9.0)
		return there[0] >= horde.get_count() - 2, 1200)
	check("all find their way back to the player", there[0] >= horde.get_count() - 5, "%d of %d within 9 m" % [there[0], horde.get_count()])
	for index in horde.get_count():
		if horde.get_agent_position(index).distance_to(player.global_position) > 12.0:
			info("still far off: %s" % horde.get_agent_position(index))
	info("step %.2f ms" % horde.step_msec)


func _get_loss_at(place: Vector3, radius: float) -> float:
	var total: float = 0.0
	for index in horde.query_circle(place, radius):
		total += horde.agents.max_healths[index] - horde.get_agent_health(index)
	return total
