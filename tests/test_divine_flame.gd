extends "res://tests/aegis_harness.gd"
## Tests the Divine Flame Fusion (Fire + Aegis): the heat of the barrier and its
## limits, the three transformations, Burning Halo, White Heat and its class
## steps.
## Run with: tests/run_all.sh divine_flame

const OUTSIDE: Vector3 = Vector3(0.0, 0.0, 10.0)

var rule: DivineFlameRule


func _run_tests() -> void:
	_listen()
	await _test_heat()
	await _test_dawn()
	await _test_sunwheel()
	await _test_lanterns()
	await _test_halo()
	await _test_white_heat()
	await _test_class_steps()


## An ability with this Fusion's transformation, about to fire.
func _fused(id: StringName, rank: int = 1) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, 3, 0, rank, true)
	ability.set("_cooldown_left", 0.03)
	return ability

func _start(id: StringName = &"", tier: int = 0) -> void:
	await _begin(id, tier)
	for kind in ["FireRing", "HaloRing", "WhitePillar", "LanternFlight"]:
		for node in _find_all(kind):
			node.free()
	TrainingBuild.unlock_fusion(player, &"divine_flame")
	_use(&"retribution", 0, 0, 1).set_physics_process(false)
	_fresh_barrier()
	await frames(4)
	rule = DivineFlameRule.find(self)
	rule.heat = 0.0
	_breaks.clear()


func _is_burning(index: int) -> bool:
	return horde.status.burn.is_burning(index)


func _test_heat() -> void:
	section("The barrier heats up and erupts")
	await _start()
	var near: int = _stand(Vector3(2.5, 0.0, 0.0))
	var far: int = _stand(Vector3(-7.5, 0.0, 0.0))
	_blow(near, 6.0)
	await frames(2)
	check("six damage are six heat", absf(rule.heat - 6.0) < 0.1, "%.1f" % rule.heat)
	rule.add_heat(10000.0)
	check("no more than twice the barrier", is_equal_approx(rule.heat, barrier.get_full() * 2.0), "%.0f of %.0f" % [rule.heat, barrier.get_full()])
	var cold: float = _lost(far)
	barrier.break_now(&"test", false)
	await frames(50)
	check("a hot break reaches far", _lost(far) > cold and _is_burning(far), "%.0f" % _lost(far))
	check("the heat is gone", rule.heat == 0.0)
	rule.add_heat(5.0)
	check("a Broken barrier takes none", rule.heat == 0.0)
	await _start()
	far = _stand(Vector3(-7.5, 0.0, 0.0))
	barrier.break_now(&"test", false)
	await frames(50)
	check("a cold break does not", _lost(far) == 0.0)


func _test_dawn() -> void:
	section("Crown of Dawn")
	for n in 3:
		await _start()
		await _hold_crowd(player.global_position, 8, 2.6)
		var nova: Ability = _fused(&"fire_ring", 1)
		nova.make_ready()
		await _wait_for(func() -> bool: return not _find_all("FireRing").is_empty(), 100)
		nova.set_physics_process(false)
		await frames(6)
		check("the way out adds no heat", rule.heat == 0.0)
		await _wait_for(func() -> bool: return _find_all("FireRing").is_empty(), 200)
		check("the way back adds some for each enemy", rule.heat >= 6.0 and rule.heat <= 15.0, "%.1f" % rule.heat)


func _test_sunwheel() -> void:
	section("Sunwheel")
	for n in 3:
		await _start()
		var first: int = _stand(Vector3(0.0, 0.0, -6.0))
		var beside: int = _stand(Vector3(1.3, 0.0, -6.0))
		rule.add_heat(40.0)
		var shield: Ability = _fused(&"shield_throw", 1)
		await _wait_for(func() -> bool: return not _find_all("ThrownShield").is_empty(), 100)
		shield.set_physics_process(false)
		check("it takes the heat along", rule.heat < 1.0, "%.1f" % rule.heat)
		await _wait_for(func() -> bool: return _find_all("ThrownShield").is_empty(), 300)
		await frames(2)
		check("it burns those it strikes and those beside", _is_burning(first) and _is_burning(beside))
		check("it brings the rest home", rule.heat > 15.0 and rule.heat < 39.0, "%.1f" % rule.heat)


func _test_lanterns() -> void:
	section("Lantern Shields")
	for n in 3:
		await _start()
		remove_abilities()
		var ability: Ability = _fused(&"guardian_shields", 1)
		await frames(20)
		ability.set("_angle", 0.0)
		var foe: int = _stand(Vector3(0.0, 0.0, -7.0))
		for m in 2:
			barrier.set("_uncaught_due", 0)
			_blow(foe)
			await frames(1)
		check("two blows do not shatter it", ability.call("get_whole_count") == 2, str(ability.call("get_whole_count")))
		# Whichever shield faces the enemy takes the blow, so give both time.
		for m in 4:
			if not _find_all("LanternFlight").is_empty():
				break
			barrier.set("_uncaught_due", 0)
			_blow(foe)
			await frames(2)
		check("a full one flies", not _find_all("LanternFlight").is_empty())
		check("one is missing", ability.call("get_whole_count") == 1)
		await _wait_for(func() -> bool: return _find_all("LanternFlight").is_empty(), 150)
		await frames(2)
		check("and bursts where the striker is", _lost(foe) > 0.0 and _is_burning(foe), "%.0f" % _lost(foe))


func _test_halo() -> void:
	section("Burning Halo")
	for n in 3:
		await _start()
		var on_ring: int = _stand(Vector3(4.6, 0.0, 0.0))
		var inside: int = _stand(Vector3(0.0, 0.0, 2.4))
		barrier.spend(20.0)
		barrier.set("_calm", -100.0)
		var before: float = barrier.get_current()
		var ability: Ability = _use(&"burning_halo", 0, 0, 1)
		check("a ring stands up", await _wait_for(func() -> bool: return not _find_all("HaloRing").is_empty(), 60))
		await frames(60)
		check("who is on it burns, who is inside does not", _is_burning(on_ring) and not _is_burning(inside))
		var gained: float = barrier.get_current() - before
		check("the barrier refills, inside the limit", gained > 0.2 and gained <= barrier.get_full() * 0.065, "%.2f of %.0f" % [gained, barrier.get_full()])
		ability.make_ready()
		await frames(20)
		check("never two", _find_all("HaloRing").size() == 1)
		await place(OUTSIDE)
		before = barrier.get_current()
		await frames(30)
		check("nothing outside", is_equal_approx(barrier.get_current(), before))


func _press() -> WhitePillar:
	player.skills.get_skill(PRIMARY).make_ready()
	player.skills.press(PRIMARY)
	var all: Array[Node] = _find_all("WhitePillar")
	return all[0] as WhitePillar if not all.is_empty() else null


func _test_white_heat() -> void:
	section("White Heat")
	await _start(&"flame_templar")
	var widths: Array[float] = []
	var damages: Array[float] = []
	for heat: float in [0.0, 30.0, 10000.0]:
		for node in _find_all("WhitePillar"):
			node.free()
		rule.heat = 0.0
		rule.add_heat(heat)
		var pillar: WhitePillar = _press()
		widths.append(pillar.radius)
		damages.append(pillar.hit.damage)
		check("the barrier is cold and whole", rule.heat == 0.0 and barrier.is_up())
	check("more heat, wider and stronger", widths[0] < widths[1] and widths[1] < widths[2] and damages[0] < damages[2], str(widths))
	for node in _find_all("WhitePillar"):
		node.free()
	for n in 3:
		await clear_horde()
		await _hold_crowd(player.global_position + Vector3(0.0, 0.0, -8.0), 10, 3.0)
		for index in horde.get_count():
			horde.agents.positions[index] = SkillAim.get_ground_point(player, 20.0) + _around(index, 10, 0.8)
		await frames(2)
		_press()
		check("it burns those under it", await _wait_for(func() -> bool: return _count_hurt() >= 8, 60), str(_count_hurt()))
		await _wait_for(func() -> bool: return _find_all("WhitePillar").is_empty(), 90)


func _test_class_steps() -> void:
	section("Walking Sun and Every Brand Burns")
	await _start(&"flame_templar", 3)
	var aim: Vector3 = SkillAim.get_ground_point(player, 20.0)
	var middle: Vector3 = aim + Vector3(6.0, 0.0, 0.0)
	await _hold_crowd(middle, 12, 0.9)
	_press()
	check("it walks to the crowd", await _wait_for(func() -> bool: return _count_hurt() >= 6, 180), "%d hurt" % _count_hurt())
	check("and goes out", await _wait_for(func() -> bool: return _find_all("WhitePillar").is_empty(), 220))
	for n in 3:
		await _start(&"flame_templar", 5)
		for m in 15:
			var index: int = spawn_tough(player.global_position + _around(m, 15, 7.0))
			horde.bodies.hold(index, 9.0)
			_brand(index)
		await frames(2)
		_press()
		var small: int = 0
		for node in _find_all("WhitePillar"):
			small += int((node as WhitePillar).is_small)
		check("twelve brands, twelve small pillars", small == 12, str(small))
		await frames(30)
		check("they burn", _count_hurt() >= 12, str(_count_hurt()))
