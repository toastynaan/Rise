extends "res://tests/aegis_pair_harness.gd"
## Tests the Broken Guard Fusion (Ki + Aegis): the eight plates, the three
## transformations, Iron Grip, Shell Breaker and the class line.
## Run with: tests/run_all.sh broken_guard

var rule: BrokenGuardRule
var flights: GuardPlates


func _run_tests() -> void:
	_listen()
	await _test_plates()
	await _test_collar_hands()
	await _test_punching_shields()
	await _test_the_ring()
	await _test_iron_grip()
	await _test_shell_breaker()
	await _test_class_line()


func _open(class_id: StringName = &"", tier: int = 0) -> void:
	await _start(&"broken_guard", class_id, tier)
	rule = BrokenGuardRule.find(self)
	flights = GuardPlates.of(self)
	await _wait_for(func() -> bool: return flights.get_flights().is_empty(), 200)
	flights.sent_count = 0


func _test_plates() -> void:
	section("Plates on the fists")
	for n in 3:
		await _open()
		var near: Foe = _still(2.0)
		var beside: Foe = _still(0.0, 3.0)
		var far: Foe = _still(8.0, 0.4)
		var past: Foe = _still(13.5)
		await _heavy([near])
		check("none while the barrier stands", flights.sent_count == 0)
		barrier.break_now(&"test", true)
		await frames(3)
		check("a break gives eight", rule.plates == 8)
		check("and no burst around the player", _hurt(beside) == 0.0)
		await _heavy([near])
		check("a heavy blow sends one", rule.plates == 7 and flights.sent_count == 1)
		var from: float = RiftSpots.flat_distance(near.get_position(), player.global_position)
		await frames(45)
		check("it strikes and Brands on its way", _hurt(far) > 0.0 and horde.status.has(far.get_index(), Status.Kind.BRANDED))
		check("10 m far", _hurt(past) == 0.0)
		check("it shoves light ones ahead of it", RiftSpots.flat_distance(near.get_position(), player.global_position) > from + 3.0)
		for k in 9:
			await _heavy([near])
		check("eight in all", rule.plates == 0 and flights.sent_count == 8, "%d" % flights.sent_count)
	await _open()
	barrier.break_now(&"test", true)
	await _wait_for(func() -> bool: return barrier.is_up(), 400)
	await frames(2)
	check("the rest vanish when it returns", rule.plates == 0)


func _test_collar_hands() -> void:
	section("Collar Hands")
	for n in 3:
		await _open()
		var branded: Array[Foe] = []
		for k in 5:
			branded.append(_still(9.0, (k - 2) * 1.3))
			AegisBrand.put(horde, branded[k])
		var plain: Foe = _still(9.0, 4.5)
		await frames(3)
		_take(&"spirit_fists", 3).set("_cooldown_left", 0.03)
		await _wait_for(func() -> bool: return not _find_all("CollarHand").is_empty(), 60)
		silence_abilities()
		var hands: int = _find_all("CollarHand").size()
		check("up to three hands go out", hands >= 2 and hands <= 3, "%d" % hands)
		await _wait_for(func() -> bool: return _find_all("CollarHand").is_empty(), 200)
		var fetched: int = branded.filter(func(foe: Foe) -> bool: return RiftSpots.flat_distance(foe.get_position(), player.global_position) < 2.6).size()
		check("each brings one Branded enemy", fetched == hands, "%d of %d" % [fetched, hands])
		check("nobody else", RiftSpots.flat_distance(plain.get_position(), player.global_position) > 6.0)
		await frames(20)
		check("on open floor", _is_everybody_safe())
	await _open()
	var brute: Foe = _still_brute(8.0)
	AegisBrand.put(horde, brute)
	await frames(3)
	_take(&"spirit_fists")
	await _wait_for(func() -> bool: return _hurt(brute) > 0.0, 100)
	await frames(30)
	check("a heavy one is only hit", _hurt(brute) > 0.0 and RiftSpots.flat_distance(brute.get_position(), player.global_position) > 6.0)


func _test_punching_shields() -> void:
	section("Punching Shields")
	for n in 3:
		await _open()
		var shields: Ability = _take(&"guardian_shields", 5)
		await frames(5)
		var whole: int = shields.call("get_whole_count")
		var far: Foe = _still(9.0)
		await frames(3)
		var struck: bool = false
		for k in 30:
			await _heavy([_first_beside()])
			if flights.sent_count > 0:
				struck = true
				break
			await frames(5)
		check("a heavy blow punches one out", struck and int(shields.call("get_whole_count")) == whole - 1, "%d of %d" % [shields.call("get_whole_count"), whole])
		check("it flies through the crowd", await _wait_for(func() -> bool: return _hurt(far) > 0.0, 60))
		check("and grows back in four seconds", await _wait_for(func() -> bool: return int(shields.call("get_whole_count")) == whole, 300))


var _beside: Foe


## Somebody to land a heavy blow on.
func _first_beside() -> Foe:
	if _beside == null or not _beside.is_alive():
		_beside = _still(3.2)
	return _beside


func _test_the_ring() -> void:
	section("The Ring")
	for n in 3:
		await _open()
		var inside: Foe = _still(2.0)
		var walker: Foe = _still(8.0, 2.0)
		_take(&"bastion")
		await _wait_for(func() -> bool: return not _find_all("RingRopes").is_empty(), 60)
		var ropes: RingRopes = _find_all("RingRopes")[0]
		silence_abilities()
		await frames(50)
		horde.agents.positions[inside.get_index()] = player.global_position + ahead * (ropes.get_parent().get("radius") - 1.0)
		var farthest: float = 0.0
		for k in 4:
			horde.agents.knock_x[inside.get_index()] = ahead.x * 14.0
			horde.agents.knock_z[inside.get_index()] = ahead.z * 14.0
			for t in 25:
				await physics_frame
				if ropes.bounce_count <= 2 and k < 2 and is_instance_valid(ropes):
					farthest = maxf(farthest, RiftSpots.flat_distance(inside.get_position(), player.global_position))
			if k < 2:
				check("knocked into the ropes it comes back", ropes.bounce_count == k + 1 and RiftSpots.flat_distance(inside.get_position(), player.global_position) < 3.6, "%d, %.1f m" % [ropes.bounce_count, RiftSpots.flat_distance(inside.get_position(), player.global_position)])
			horde.agents.positions[inside.get_index()] = player.global_position + ahead * (ropes.get_parent().get("radius") - 1.0)
		check("twice at most", ropes.bounce_count == 2, "%d" % ropes.bounce_count)
		check("nobody bounces on the way in", walker.is_alive())
		await _wait_for(func() -> bool: return _find_all("BastionRing").is_empty(), 300)


func _test_iron_grip() -> void:
	section("Iron Grip")
	for n in 3:
		await _open()
		var brute: Foe = _still_brute(1.8)
		var branded: Foe = _still(3.5, 1.5)
		var plain: Foe = _still(3.5, -1.5)
		AegisBrand.put(horde, branded)
		AegisBrand.put(horde, plain, 0.01)
		var grip: Ability = _take(&"iron_grip")
		await _wait_for(func() -> bool: return grip.call("is_waiting"), 60)
		_blow(branded.get_index())
		check("a light blow is not worth it", grip.call("is_waiting"))
		_fresh_barrier()
		_blow(brute.get_index())
		check("the blow is caught", barrier.get_share() >= 0.99 and not grip.call("is_waiting"))
		await frames(4)
		check("the brute is held", grip.call("get_held") != null)
		var before: float = _hurt(branded)
		var nothing: float = _hurt(plain)
		var punch: HitInfo = _make_hit(40.0, Schools.School.KI)
		brute.strike(punch, ahead)
		await frames(4)
		var felt: float = _hurt(branded) - before
		check("a Branded one feels half of a punch", felt > 12.0 and felt < 40.0, "%.0f" % felt)
		check("others feel nothing", _hurt(plain) == nothing)
		await frames(130)
		check("it lets go after two seconds", grip.call("get_held") == null)
		check("the next hand comes after the cooldown", not grip.call("is_waiting"))
	await _open()
	var boss: BigEnemy = _still_boss(3.0)
	await frames(3)
	var hand: Ability = _take(&"iron_grip")
	await _wait_for(func() -> bool: return hand.call("is_waiting"), 60)
	horde.strikes.last_striker = Foe.from_boss(boss)
	health.take_damage(6.0)
	await frames(3)
	check("a boss is not held but comes late", hand.call("get_held") == null and boss.late_by >= 1.0)
	boss.free()


func _test_shell_breaker() -> void:
	section("Shell Breaker")
	for n in 3:
		await _open(&"gauntlet_knight")
		var middle: Foe = _still(8.0)
		var wing: Foe = _still(8.0, 3.3)
		var wide: Foe = _still(8.0, 6.5)
		await _press_skill()
		await frames(3)
		check("the barrier is Broken, with eight plates", barrier.is_broken() and rule.plates == 8)
		await frames(50)
		check("a wall 8 m wide goes out", _hurt(middle) > 0.0 and _hurt(wing) > 0.0 and _hurt(wide) == 0.0)
		flights.sent_count = 0
		await _press_skill()
		await frames(2)
		check("Broken already: all plates at once", flights.sent_count == 8 and rule.plates == 0, "%d" % flights.sent_count)
		await _press_skill()
		await frames(2)
		check("and one more when none are left", flights.sent_count == 9)
	await _open(&"gauntlet_knight")
	_blow(-1, barrier.get_full() * 0.9)
	var wing: Foe = _still(8.0, 3.3)
	await _press_skill()
	await frames(50)
	check("a worn barrier makes a narrow wall", _hurt(wing) == 0.0)


func _test_class_line() -> void:
	section("The class line")
	for n in 3:
		await _open(&"gauntlet_knight", 3)
		var foe: Foe = _still_brute(5.0)
		var near: Foe = _still_brute(2.0)
		barrier.break_now(&"test", true)
		await frames(3)
		await _heavy([near])
		await _wait_for(func() -> bool: return _hurt(foe) > 0.0, 60)
		var before: float = _hurt(foe)
		check("Iron Champion: the plate comes back and hits again", await _wait_for(func() -> bool: return _hurt(foe) > before * 1.5, 90))
		check("it is not given back", rule.plates == 7)
	await _open(&"gauntlet_knight", 5)
	var aim: Foe = _still_brute(2.0)
	var far: Foe = _still(12.0, 1.8)
	barrier.break_now(&"test", true)
	await frames(3)
	for k in 7:
		await _heavy([aim])
	await frames(60)
	var before: float = _hurt(far)
	await _heavy([aim])
	check("the eighth is a fist", not flights.get_flights().is_empty() and flights.get_flights()[-1].shape == GuardPlates.Shape.FIST)
	await frames(60)
	check("wide and far", _hurt(far) > before + 30.0, "%.0f" % (_hurt(far) - before))
