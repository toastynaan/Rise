extends "res://tests/aegis_pair_harness.gd"
## Tests the Misdirection Fusion (Aegis + Void): blows that come out beside the
## toughest enemy in sight, their limits, the three transformations, Wrong
## Turn, Wrong Target and the class line.
## Run with: tests/run_all.sh misdirection

var rule: MisdirectionRule


func _run_tests() -> void:
	_listen()
	await _test_target()
	await _test_blows()
	await _test_swing_at_nothing()
	await _test_shield_door()
	await _test_two_rings()
	await _test_wrong_turn()
	await _test_wrong_target()
	await _test_class_line()


func _open(class_id: StringName = &"", tier: int = 0) -> void:
	await _start(&"misdirection", class_id, tier)
	rule = MisdirectionRule.find(self)
	rule.blows.landed_count = 0


func _test_target() -> void:
	section("The target")
	await _open()
	_still(4.0)
	var brute: Foe = _still_brute(10.0)
	await frames(16)
	check("the heavy one is the target", rule.get_target() != null and rule.get_target().get_key() == brute.get_key())
	var boss: BigEnemy = _still_boss(14.0)
	await frames(16)
	check("a boss comes before it", rule.get_target().get_boss() == boss)
	boss.free()
	horde.agents.positions[brute.get_index()] = player.global_position - ahead * 14.0
	await frames(16)
	check("nobody behind the camera", rule.get_target() != null and rule.get_target().get_key() != brute.get_key())


func _test_blows() -> void:
	section("Blows out of rifts")
	for n in 3:
		await _open()
		var brute: Foe = _still_brute(9.0)
		var striker: Foe = _still(1.2)
		await frames(16)
		var share: float = barrier.get_share()
		_blow(striker.get_index(), 6.0)
		check("the barrier takes the blow", barrier.get_share() < share)
		check("it comes out beside the target", await _wait_for(func() -> bool: return _hurt(brute) > 0.0, 40))
		await frames(20)
		check("once, for one attacker", rule.blows.landed_count == 1, "%d" % rule.blows.landed_count)
		check("for about an answer", absf(_hurt(brute) - aegis.get_answer_damage()) < aegis.get_answer_damage() * 0.5, "%.1f" % _hurt(brute))
		check("and it is Corrupted", horde.status.has(brute.get_index(), Status.Kind.CORRUPTED))
	await _open()
	var brute: Foe = _still_brute(9.0)
	var ring: Array[Foe] = []
	for n in 9:
		ring.append(_still(cos(TAU * n / 9.0) * 1.2, sin(TAU * n / 9.0) * 1.2))
	await frames(16)
	_blow(ring[0].get_index())
	await frames(40)
	check("five at most from a crowd", rule.blows.landed_count == 5, "%d" % rule.blows.landed_count)
	var hurt: float = _hurt(brute)
	barrier.break_now(&"test", false)
	await frames(2)
	_blow(ring[0].get_index())
	await frames(40)
	check("none while Broken", _hurt(brute) == hurt)
	await _open()
	var boss: BigEnemy = _still_boss(9.0)
	var near: Foe = _still(1.2)
	await frames(16)
	_blow(near.get_index())
	check("a boss feels it too", await _wait_for(func() -> bool: return _hurt(Foe.from_boss(boss)) > 0.0, 40))
	boss.free()


func _test_swing_at_nothing() -> void:
	section("Swing at Nothing")
	for n in 3:
		await _open()
		var brute: Foe = _still_brute(11.0)
		for k in 10:
			_still(cos(TAU * k / 10.0) * 2.0, sin(TAU * k / 10.0) * 2.0)
		await frames(16)
		var field: Ability = _take(&"null_field")
		check("those it pushes strike the target", await _wait_for(func() -> bool: return rule.blows.landed_count > 0, 60))
		field.set("_cooldown_left", 9.0)
		await frames(30)
		check("five a pulse at most", rule.blows.landed_count <= 5 and _hurt(brute) > 0.0, "%d" % rule.blows.landed_count)


func _test_shield_door() -> void:
	section("Shield Door")
	for n in 3:
		await _open()
		for k in 8:
			_still(16.0 + k % 2, k - 3.5)
		await frames(3)
		_take(&"rift_portal")
		check("a door opens", await _wait_for(func() -> bool: return Portals.find(self) != null and not Portals.find(self).all.is_empty(), 60))
		var door: Portal = Portals.find(self).all[0]
		var far: Vector3 = door.far
		Input.action_press("move_right")
		await frames(40)
		var gap: Vector3 = RiftSpots.flat(door.near - player.global_position)
		check("it rides with the player", gap.length() < 1.6, "%.1f m" % gap.length())
		check("on the leading side", gap.normalized().dot(RiftSpots.flat(player.velocity).normalized()) > 0.9)
		check("the far mouth stays", door.far == far)
		release_all()
		await frames(10)
		var foe: Foe = Foe.from_swarm(horde, spawn_tough(door.near + door.near_way * 0.2))
		check("who runs into it is sent away", await _wait_for(func() -> bool: return foe.get_index() != -1 and RiftSpots.flat_distance(foe.get_position(), player.global_position) > 6.0, 60))
	check("everybody is on open floor", _is_everybody_safe())


func _test_two_rings() -> void:
	section("Two Rings")
	for n in 3:
		await _open()
		var brute: Foe = _still_brute(11.0)
		var beside: Foe = _still(11.0, 2.0)
		var striker: Foe = _still(1.2)
		_still(2.0, 1.0)
		await frames(16)
		_take(&"bastion")
		check("two rings stand", await _wait_for(func() -> bool: return _find_all("BastionRing").size() == 2, 60))
		await frames(20)
		var before: float = _hurt(beside)
		_blow(striker.get_index())
		await frames(5)
		check("those beside the target are answered", _hurt(beside) > before)
		check("who strikes far from it is not in it", _hurt(brute) > 0.0)
		before = _hurt(beside)
		await place(player.global_position - ahead * 7.0)
		_blow(striker.get_index())
		await frames(5)
		check("not once the player has left the first", _hurt(beside) == before)
		check("both end together", await _wait_for(func() -> bool: return _find_all("BastionRing").is_empty(), 420))


func _test_wrong_turn() -> void:
	section("Wrong Turn")
	for n in 3:
		await _open()
		var brute: Foe = _still_brute(3.0)
		var crowd: Array[Foe] = []
		for k in 12:
			crowd.append(_still(9.0 + k % 3 * 0.6, (k / 3 - 1.5) * 0.6))
		await frames(3)
		_take(&"wrong_turn")
		check("a rift hangs before the toughest", await _wait_for(func() -> bool: return not _find_all("WrongTurnRift").is_empty(), 60))
		var hung: WrongTurnRift = _find_all("WrongTurnRift")[0]
		check("before the brute", hung.foe.get_key() == brute.get_key())
		check("its blow goes in", WrongTurnRift.swallows(self, brute, EnemyAttacks.Style.TOUCH) and not WrongTurnRift.swallows(self, crowd[0], EnemyAttacks.Style.TOUCH))
		await frames(4)
		var hurt: int = crowd.filter(func(foe: Foe) -> bool: return _hurt(foe) > 0.0).size()
		check("and comes out in the crowd", hurt >= 4, "%d" % hurt)
		check("it lasts four seconds", await _wait_for(func() -> bool: return _find_all("WrongTurnRift").is_empty(), 300))

	# A real strike of a real brute does not reach the barrier.
	await _open()
	var index: int = _spawn_brute(player.global_position + ahead * 1.6)
	await frames(3)
	var real: Foe = Foe.from_swarm(horde, index)
	var rift_node: WrongTurnRift = WrongTurnRift.new()
	rift_node.foe = real
	rift_node.left = 6.0
	rift_node.make_blow = func(_worth: float) -> HitInfo: return _make_hit(1.0)
	arena.add_child(rift_node)
	var swallowed: bool = await _wait_for(func() -> bool: return rift_node.swallowed_count > 0, 300)
	check("a brute that really strikes hits nothing", swallowed and barrier.get_share() >= 0.99)
	rift_node.free()

	await _open()
	var boss: BigEnemy = _still_boss(4.0)
	await frames(3)
	_take(&"wrong_turn")
	await _wait_for(func() -> bool: return not _find_all("WrongTurnRift").is_empty(), 60)
	var before_boss: WrongTurnRift = _find_all("WrongTurnRift")[0]
	check("before a boss for two", before_boss.foe.get_boss() == boss and before_boss.left < 2.1)
	health.invulnerable = false
	_open_player()
	EnemyAttacks.hit_line(boss.get_node("AI"), boss.global_position, -ahead, 20.0, 1.0, 5.0)
	EnemyAttacks.hit_circle(boss.get_node("AI"), player.global_position, 3.0, 5.0)
	check("its shot and its cleave go in", barrier.get_share() >= 0.99)
	await frames(3)
	check("both come out", before_boss.swallowed_count == 2, "%d" % before_boss.swallowed_count)
	boss.free()


func _test_wrong_target() -> void:
	section("Wrong Target")
	for n in 3:
		await _open(&"riftguard")
		var brute: Foe = _still_brute(12.0)
		for k in 28:
			_still(cos(TAU * k / 28.0) * (1.4 + k % 3 * 0.8), sin(TAU * k / 28.0) * (1.4 + k % 3 * 0.8))
		await _press_skill()
		await frames(2)
		var gap: float = RiftSpots.flat(player.global_position - brute.get_position()).dot(ahead)
		check("the player stands behind the one aimed at", gap > 1.0 and gap < 4.0, "%.1f m" % gap)
		await frames(80)
		check("twenty blows land on it", rule.blows.landed_count == 20, "%d" % rule.blows.landed_count)
		check("they hurt", _hurt(brute) > 150.0, "%.0f" % _hurt(brute))
	await _open(&"riftguard")
	var boss: BigEnemy = _still_boss(12.0)
	for k in 28:
		_still(cos(TAU * k / 28.0) * 2.5, sin(TAU * k / 28.0) * 2.5)
	await _press_skill()
	await frames(90)
	var share: float = _hurt(Foe.from_boss(boss)) / boss.health.max_health
	check("a boss loses 5% at most", share > 0.01 and share <= 0.0501, "%.1f%%" % (share * 100.0))
	boss.free()
	await _open(&"riftguard")
	await _press_skill()
	check("without a target it is not used", player.skills.get_skill(PRIMARY).is_ready())


func _test_class_line() -> void:
	section("The class line")
	await _open(&"riftguard", 3)
	var first: Foe = _still_brute(9.0, -3.0)
	var second: Foe = _still_brute(9.0, 3.0)
	var striker: Foe = _still(1.2)
	await frames(30)
	_blow(striker.get_index())
	await frames(30)
	check("Void Templar: both of the toughest feel it", _hurt(first) > 0.0 and _hurt(second) > 0.0)
	await _open(&"riftguard", 5)
	var beside: Foe = _still(9.0, 2.0)
	_still_brute(9.0)
	striker = _still(1.2)
	await frames(30)
	for n in MisdirectionRule.HAND_EVERY:
		_fresh_barrier()
		_blow(striker.get_index(), 1.0)
		await frames(2)
	check("the fifteenth brings the hand", _find_all("GiantHand").size() == 1)
	await frames(30)
	check("it hurts those around the target", _hurt(beside) > aegis.get_answer_damage() * 3.0, "%.0f" % _hurt(beside))
