extends "res://tests/aegis_guard_harness.gd"
## Tests the Shatterguard Fusion (Blade + Aegis): the swords made of the broken
## barrier, Riposte, Sword and Shield, Polished Steel, Trial by Combat, Break
## the Vow and the Oathblade line.
## Run with: tests/run_all.sh shatterguard

var rule: ShatterguardRule:
	get:
		return ShatterguardRule.of(player)


func _run_tests() -> void:
	_listen()
	await _test_rule()
	await _test_riposte()
	await _test_sword_and_shield()
	await _test_polished_steel()
	await _test_trial()
	await _test_vow()
	await _test_class_line()


func _test_rule() -> void:
	section("The broken barrier")
	await _begin_pair(&"oathblade")
	check("the rule runs", rule != null)
	for n in 3:
		await clear_horde()
		await _mend()
		var near: int = _stand_at(player.global_position + Vector3(1.6, 0.0, 0.0))
		var far: int = _stand_at(player.global_position + Vector3(8.0, 0.0, 0.0))
		_break_by(near)
		await frames(3)
		check("break %d: a sword for every ten points" % (n + 1), rule.swords.count() == clampi(roundi(barrier.get_full() / 10.0), 4, 16), "%d" % rule.swords.count())
		await frames(150)
		check("they cut who is near", _lost(near) > 0.0, "%.0f" % _lost(near))
		check("and nobody else", _lost(far) == 0.0)
		check("they block nothing", _blow(near, 3.0) and _landed.back().landing != AegisBlow.Landing.CAUGHT)
		check("Broken lasts as long", barrier.get_broken_left() > 2.0)
		check("they are there to the end", await _wait_for(func() -> bool: return barrier.is_up(), 400) and not rule.swords.is_empty())
		check("then they fly together", await _wait_for(func() -> bool: return rule.swords.is_empty(), 60))
	player.traits.remove(&"shatterguard")
	await frames(3)
	check("without the Fusion the rule is gone", rule == null and barrier.piece_takers.is_empty())
	player.traits.add(&"shatterguard")


func _test_riposte() -> void:
	section("Riposte")
	await _begin_pair(&"oathblade")
	var ability: Ability = _use_form(&"cleave")
	for n in 3:
		await clear_horde()
		await _mend()
		_stop(ability)
		var tough: int = _spawn_brute(player.global_position + Vector3(0.0, 0.0, -3.0))
		horde.agents.speeds[tough] = 0.0
		var striker: int = _stand_at(player.global_position + Vector3(2.5, 0.0, 1.5))
		ability._cooldown_left = 0.0
		await frames(60)
		check("wait %d: nothing yet" % (n + 1), _lost(tough) == 0.0 and _lost(striker) == 0.0)
		_blow(striker, 1.0)
		await frames(8)
		check("it lands on whoever struck", _lost(striker) > 0.0 and _lost(tough) <= 0.0, "%.0f" % _lost(striker))
	await clear_horde()
	_stop(ability)
	var brute: int = _spawn_brute(player.global_position + Vector3(0.0, 0.0, -3.0))
	horde.agents.speeds[brute] = 0.0
	ability._cooldown_left = 0.0
	await frames(10)
	_blow(brute, 1.0)
	await frames(8)
	check("a tough enemy loses a piece of armor", horde.agents.openings[brute] != 0)
	horde.agents.healths[brute] = TOUGH
	ability._cooldown_left = 0.0
	await frames(120)
	check("no blow, no cut", _lost(brute) == 0.0)
	check("after three seconds it cuts all the same", await _wait_for(func() -> bool: return _lost(brute) > 0.0, 90))


func _test_sword_and_shield() -> void:
	section("Sword and Shield")
	await _begin_pair(&"oathblade")
	var ability: Ability = _use_form(&"guardian_shields")
	ability._values["regrow"] = 0.6
	for n in 3:
		await clear_horde()
		await _mend()
		await frames(45)
		var striker: int = _stand_at(player.global_position + Vector3(4.0, 0.0, 0.0))
		_blow(striker, 5.0)
		check("shield %d breaks for the blow" % (n + 1), barrier.get_share() > 0.99)
		check("the sword takes an arm", await _wait_for(func() -> bool: return horde.bodies.has(striker, HordeBodies.Flag.MAIMED), 60))
		# After a caught blow one goes through.
		_blow(striker, 1.0)
	await clear_horde()
	await _mend()
	await frames(45)
	var brute: int = _spawn_brute(player.global_position + Vector3(4.0, 0.0, 0.0))
	horde.agents.speeds[brute] = 0.0
	_blow(brute, 5.0)
	check("a tough enemy loses armor", await _wait_for(func() -> bool: return horde.agents.openings[brute] != 0, 60))


func _test_polished_steel() -> void:
	section("Polished Steel")
	await _begin_pair(&"oathblade")
	var ability: Ability = _use_form(&"mirror_ward")
	for n in 3:
		_stop(ability)
		await clear_horde()
		await _mend()
		await _wait_for(func() -> bool: return ability._mirrors.is_empty(), 300)
		var striker: int = _stand_at(player.global_position + Vector3(2.6, 0.0, 0.0))
		var behind: int = _stand_at(player.global_position + Vector3(5.0, 0.0, 0.0))
		ability._cooldown_left = 0.0
		if not await _wait_for(func() -> bool: return not ability._mirrors.is_empty(), 60):
			check("a mirror opens", false)
			continue
		check("mirror %d is a sword" % (n + 1), ability._mirrors[0].mesh == AegisLook.blade())
		_blow(striker, 1.0)
		await frames(3)
		var copies: Array[AegisReflections.Copy] = AegisReflections.of(self).get_copies()
		check("the reflection is armed", copies.size() == 1 and copies[0].visual.get_child_count() == 1)
		check("whoever it meets loses an arm", await _wait_for(func() -> bool: return horde.bodies.has(striker, HordeBodies.Flag.MAIMED) and horde.bodies.has(behind, HordeBodies.Flag.MAIMED), 90))
		_blow(striker, 1.0)


func _clear_rings() -> void:
	for ring in _find_all("DuelingRing"):
		ring.free()


func _test_trial() -> void:
	section("Trial by Combat")
	await _begin_pair(&"oathblade")
	var ability: Ability = _use(&"trial_by_combat", 0, 0, 1)
	for n in 3:
		_stop(ability)
		await clear_horde()
		await _mend()
		_clear_rings()
		var middle: Vector3 = player.global_position + Vector3(0.0, 0.0, -3.0)
		var brute: int = _spawn_brute(middle)
		horde.agents.speeds[brute] = 0.0
		var on_line: int = _stand_at(middle + Vector3(5.0, 0.0, 0.0))
		var inside: int = _stand_at(middle + Vector3(2.0, 0.0, 0.0))
		ability._cooldown_left = 0.0
		await frames(12)
		_stop(ability)
		var rings: Array[Node] = _find_all("DuelingRing")
		check("ring %d is around the tough one" % (n + 1), rings.size() == 1 and rings[0].global_position.distance_to(middle) < 0.6)
		await frames(20)
		var first: float = _lost(on_line)
		await frames(90)
		check("the line cuts once", first > 0.0 and _lost(on_line) == first, "%.0f" % first)
		check("those inside are left alone", _lost(inside) == 0.0 and _lost(brute) == 0.0)
		var side: int = ArmorSides.side_of(RiftSpots.flat(horde.agents.positions[brute] - player.global_position).normalized(), horde.agents.yaws[brute])
		_blow(brute, 1.0)
		await frames(3)
		check("a blow of the tough one opens its armor on this side", horde.agents.openings[brute] == 1 << side)
		_blow(inside, 1.0)
		await frames(3)
		check("a blow of another does not", horde.agents.openings[brute] == 1 << side)
	await clear_horde()
	_clear_rings()
	var boss: BigEnemy = _add_boss(player.global_position + Vector3(0.0, 0.0, -4.0))
	boss.get_node("AI").set_physics_process(false)
	await frames(3)
	ability._cooldown_left = 0.0
	await frames(12)
	horde.strikes.last_striker = Foe.from_boss(boss)
	_open_player()
	health.take_damage(1.0)
	await frames(3)
	check("a boss's too", boss.openings != 0)
	boss.free()
	_clear_rings()
	_stand_at(player.global_position + Vector3(3.0, 0.0, 0.0))
	ability._cooldown_left = 0.0
	await frames(15)
	_stop(ability)
	var last: Array[Node] = _find_all("DuelingRing")
	check("with no tough one it is around the player", last.size() == 1 and last[0].global_position.distance_to(player.global_position) < 0.5)
	check("it lasts six seconds", await _wait_for(func() -> bool: return _find_all("DuelingRing").is_empty(), 420))


func _test_vow() -> void:
	section("Break the Vow")
	await _begin_pair(&"oathblade")
	for n in 3:
		await clear_horde()
		await _mend()
		await _wait_for(func() -> bool: return rule.swords.is_empty(), 60)
		var far: int = _stand_at(player.global_position + _ahead() * 11.0)
		var behind: int = _stand_at(player.global_position - _ahead() * 6.0)
		_press()
		await frames(3)
		var full: int = rule.swords.count()
		check("vow %d breaks the barrier" % (n + 1), barrier.is_broken() and full >= 4, "%d swords" % full)
		check("they cut 11 m away", await _wait_for(func() -> bool: return _lost(far) > 0.0, 60) and _lost(behind) == 0.0)
		check("and come back to circle", await _wait_for(func() -> bool: return rule.swords.count_flying() == 0, 90) and rule.swords.count() == full)
		await frames(60)
		var before: float = _lost(far)
		_press()
		check("while Broken they are thrown again", await _wait_for(func() -> bool: return _lost(far) > before, 60) and rule.swords.count() == full)
	await clear_horde()
	await _mend()
	await _wait_for(func() -> bool: return rule.swords.is_empty(), 60)
	barrier.spend(barrier.get_full() * 0.75)
	_press()
	await frames(3)
	check("a worn barrier gives fewer", rule.swords.count() == ShatterguardRule.LEAST_SWORDS, "%d" % rule.swords.count())
	remove_abilities()
	rule.swords.gather()
	await _wait_for(func() -> bool: return rule.swords.is_empty(), 90)
	_press()
	await frames(3)
	check("with no barrier at all four fly", rule.swords.count() == 4)
	check("and go when they are back", await _wait_for(func() -> bool: return rule.swords.is_empty(), 150))


func _test_class_line() -> void:
	section("The Oathblade line")
	await _begin_pair(&"oathblade", 3)
	check("Fallen Arms comes at Epic", player.traits.has(&"fallen_arms") and not player.traits.has(&"the_last_word"))
	_break_by(-1)
	await frames(3)
	var start: int = rule.swords.count()
	for n in 60:
		horde.spawn(0, player.global_position + _around(n, 60, 2.0 + n % 3))
		horde.agents.healths[horde.get_count() - 1] = 1.0
	check("kills add swords", await _wait_for(func() -> bool: return rule.swords.count() == start + 8, 240), "%d to %d" % [start, rule.swords.count()])
	await frames(40)
	check("eight at most", rule.swords.count() <= start + 8)
	await _begin_pair(&"oathblade", 5)
	for n in 3:
		await clear_horde()
		await _mend()
		await _wait_for(func() -> bool: return rule.swords.is_empty(), 60)
		var away: Array[int] = []
		for m in 4:
			away.append(_stand_at(player.global_position + _around(m, 4, 7.0)))
		_break_by(-1)
		await frames(200)
		check("nobody at 7 m is cut before", away.all(func(index: int) -> bool: return _lost(index) == 0.0), "%s, %d swords, %d here" % [away.map(func(index: int) -> float: return _lost(index)), rule.swords.count(), horde.get_count()])
		check("the Last Word reaches all four", await _wait_for(func() -> bool: return away.all(func(index: int) -> bool: return _lost(index) > 0.0), 120))
	check("the skill recovers sooner", player.traits.has(&"fusion_skill_haste"))
