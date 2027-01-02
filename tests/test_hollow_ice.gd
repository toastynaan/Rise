extends "res://tests/aegis_harness.gd"
## Tests the Hollow Ice Fusion (Aegis + Frost): the shell the barrier leaves and
## who is fooled by it, the three transformations, Winter Guard, Shell Game and
## its class steps.
## Run with: tests/run_all.sh hollow_ice

var ice: IceRules


func _run_tests() -> void:
	_listen()
	ice = IceRules.find(self)
	await _test_shell()
	await _test_limits()
	await _test_fringe()
	await _test_sentence()
	await _test_likeness()
	await _test_guard()
	await _test_shell_game()
	await _test_class_steps()


## An ability with this Fusion's transformation, about to fire.
func _fused(id: StringName, rank: int = 1) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, 3, 0, rank, true)
	ability.set("_cooldown_left", 0.03)
	return ability

func _start(id: StringName = &"", tier: int = 0) -> void:
	await _begin(id, tier)
	for kind in ["HollowShells", "WinterSuits", "IcePrison"]:
		for node in _find_all(kind):
			node.free()
	TrainingBuild.unlock_fusion(player, &"hollow_ice")
	_use(&"retribution", 0, 0, 1).set_physics_process(false)
	_fresh_barrier()
	await frames(4)


func _shells() -> HollowShells:
	var all: Array[Node] = _find_all("HollowShells")
	return all[0] as HollowShells if not all.is_empty() else null


func _crowd(count: int, center: Vector3, radius: float) -> void:
	for n in count:
		spawn_tough(center + _around(n, count, radius * (0.8 + 0.2 * (n % 2))))


func _test_shell() -> void:
	section("The barrier leaves a hollow shell")
	for n in 3:
		await _start()
		_crowd(12, player.global_position, 3.0)
		await frames(2)
		var brute: int = _spawn_brute(player.global_position + Vector3(1.0, 0.0, 0.0))
		barrier.break_now(&"test")
		await frames(3)
		check("a shell stands where the barrier broke", _shells() != null and _shells().places[0].distance_to(OPEN_GROUND) < 1.0)
		check("nobody is thrown", _count_hurt() == 0, str(_count_hurt()))
		check("a heavy one turns Brittle", ice.is_brittle(brute))
		health.invulnerable = true
		player.global_position = OPEN_GROUND + Vector3(0.0, 0.0, 14.0)
		check("they go for the shell and freeze to it", await _wait_for(func() -> bool: return _shells() != null and _shells().stuck.size() >= 8, 170), str(_shells().stuck.size() if _shells() != null else -1))
		check("it shatters by itself and hurts them", await _wait_for(func() -> bool: return _shells() == null, 200) and _count_hurt() >= 8, str(_count_hurt()))
		await frames(3)
		check("nobody stays lost or frozen", ice.count_frozen() == 0 and horde.lost.count() == 0, "%d, %d" % [ice.count_frozen(), horde.lost.count()])


func _test_limits() -> void:
	section("Its limits")
	await _start()
	_crowd(45, player.global_position, 3.4)
	health.invulnerable = true
	barrier.break_now(&"test")
	await _wait_for(func() -> bool: return _shells() != null and _shells().lured.size() + _shells().stuck.size() > 0, 30)
	var most: int = 0
	for n in 100:
		await physics_frame
		most = maxi(most, _shells().lured.size() + _shells().stuck.size() if _shells() != null else 0)
	check("no more than twenty are fooled", most > 12 and most <= 20, str(most))
	var struck: bool = false
	for serial: int in _shells().stuck:
		horde.damage_agent(horde.agents.find(serial), _make_hit(1.0), Vector3.ZERO)
		struck = true
		break
	await frames(3)
	check("a hit of the player shatters it early", struck and _shells() == null)
	await _start()
	_crowd(10, player.global_position, 2.0)
	for index in horde.get_count():
		ice.freeze(index, 1.0)
		ice.thaw(index)
	health.invulnerable = true
	barrier.break_now(&"test")
	await frames(60)
	check("those that cannot freeze yet ignore it", _shells() != null and _shells().lured.is_empty() and _shells().stuck.is_empty())
	var boss: BigEnemy = _add_boss(_shells().places[0] + Vector3(1.0, 0.0, 0.0))
	await frames(5)
	check("a boss turns Brittle", ice.get_boss_ice(boss) != null)
	boss.free()


func _test_fringe() -> void:
	section("Icicle Fringe")
	for n in 3:
		await _start()
		var foe: int = _stand(Vector3(0.0, 0.0, -4.0))
		var behind: int = _stand(Vector3(0.0, 0.0, -6.5))
		var shards: Ability = _fused(&"water_bolt", 3)
		var fringe: Callable = func() -> int: 
			var hung: IcicleFringe = (shards.get("_ice") as IceVolley).get("_fringe")
			return hung.count if hung != null else 0
		await _wait_for(func() -> bool: return fringe.call() >= 5, 600)
		shards.set_physics_process(false)
		var waiting: int = fringe.call()
		check("shards wait on the barrier", waiting >= 5 and waiting <= 12 and _lost(foe) == 0.0, str(waiting))
		_blow(foe)
		await frames(40)
		check("a blow fires three", fringe.call() == waiting - 3, str(fringe.call()))
		check("through the striker and into those behind", _lost(foe) > 0.0 and _lost(behind) > 0.0)
		barrier.break_now(&"test", false)
		await frames(3)
		check("the rest fly when it breaks", fringe.call() == 0)
		shards.set_physics_process(true)
		var before: float = _lost(foe)
		check("while Broken they fly as usual", await _wait_for(func() -> bool: return _lost(foe) > before, 200) and fringe.call() == 0)


func _test_sentence() -> void:
	section("Shared Sentence")
	for n in 3:
		await _start()
		var brute: int = _spawn_brute(player.global_position + Vector3(0.0, 0.0, -9.0))
		horde.agents.max_healths[brute] *= 5.0
		horde.agents.healths[brute] *= 5.0
		var striker: int = _stand(Vector3(0.0, 0.0, 1.5))
		var ability: Ability = _fused(&"ice_prison", 1)
		await _wait_for(func() -> bool: return ice.get_ice(brute) != null, 100)
		ability.set_physics_process(false)
		var before: float = ice.get_ice(brute).stored
		_blow(striker)
		await frames(3)
		var after: float = ice.get_ice(brute).stored
		check("the ice stores an answer given elsewhere", after >= before + 9.0, "%.0f to %.0f" % [before, after])
		ice.get_ice(brute).limit = after + 1.0
		_blow(striker)
		await frames(3)
		check("the limit holds", ice.get_ice(brute).stored <= after + 1.01, "%.0f" % ice.get_ice(brute).stored)


func _test_likeness() -> void:
	section("Frozen Likeness")
	for n in 3:
		await _start()
		var foe: int = _stand(Vector3(0.0, 0.0, -5.0))
		var ward: Ability = _fused(&"mirror_ward", 1)
		await _wait_for(func() -> bool: return not (ward.get("_mirrors") as Array).is_empty(), 100)
		barrier.set("_uncaught_due", 0)
		_blow(foe)
		var statues: Callable = func() -> int: return (ward.get("_likeness") as FrozenLikeness).count_statues() if ward.get("_likeness") != null else 0
		check("the reflection stays standing", await _wait_for(func() -> bool: return statues.call() == 1, 120), str(statues.call()))
		await frames(20)
		check("it does not fade", statues.call() == 1)
		barrier.set("_uncaught_due", 0)
		var before: float = _lost(foe)
		_blow(foe)
		await frames(3)
		check("the next blow sends it off again", statues.call() == 0 and AegisReflections.of(self).get_copies().size() == 2, str(AegisReflections.of(self).get_copies().size()))
		await _wait_for(func() -> bool: return AegisReflections.of(self).get_copies().is_empty(), 200)
		check("it hits, and stands only once", _lost(foe) > before and statues.call() == 1, str(statues.call()))


func _test_guard() -> void:
	section("Winter Guard")
	for n in 3:
		await _start()
		health.invulnerable = true
		for m in 30:
			spawn_tough(player.global_position + Vector3(m % 10 * 0.7 - 3.2, 0.0, -6.0 - floorf(m * 0.1)))
		var guard: Ability = _use(&"winter_guard", 0, 0, 1)
		check("the row stands up", await _wait_for(func() -> bool: return not _find_all("WinterSuits").is_empty(), 60))
		guard.set_physics_process(false)
		var row: WinterSuits = _find_all("WinterSuits")[0]
		check("five suits", row.count_standing() == 5, str(row.count_standing()))
		check("each grabs one", await _wait_for(func() -> bool: return ice.count_frozen() >= 3, 240))
		check("they do not hold more than one each", is_instance_valid(row) and row.grabbed <= 5 and ice.count_frozen() <= row.grabbed, "%d, %d" % [row.grabbed if is_instance_valid(row) else -1, ice.count_frozen()])
		check("the pairs shatter", await _wait_for(func() -> bool: return _count_hurt() >= 3, 160), str(_count_hurt()))
		await _wait_for(func() -> bool: return _find_all("WinterSuits").is_empty(), 420)
		check("the row is gone", _find_all("WinterSuits").is_empty())
	await _start()
	health.invulnerable = true
	var brute: int = _spawn_brute(player.global_position + Vector3(0.0, 0.0, -3.4))
	_use(&"winter_guard", 0, 0, 1)
	check("a heavy enemy turns Brittle", await _wait_for(func() -> bool: return ice.is_brittle(brute), 120))


func _test_shell_game() -> void:
	section("Shell Game")
	for n in 3:
		await _start(&"frostguard")
		health.invulnerable = true
		var middle: Vector3 = SkillAim.get_ground_point(player, 15.0)
		_crowd(50, middle, 6.0)
		await frames(2)
		var before: float = barrier.get_share()
		player.skills.press(PRIMARY)
		await frames(2)
		var shells: HollowShells = _shells()
		check("four shells, and a whole barrier", shells != null and shells.places.size() == 4 and barrier.get_share() == before)
		var most: int = 0
		var stuck: int = 0
		while is_instance_valid(shells):
			most = maxi(most, shells.lured.size() + shells.stuck.size())
			stuck = maxi(stuck, shells.stuck.size())
			await physics_frame
		check("up to forty turn on them", most > 20 and most <= 40, str(most))
		check("most of them freeze", stuck >= 15, str(stuck))
		await frames(2)
		check("and are hurt when all shatter", _count_hurt() >= stuck - 2, "%d of %d" % [_count_hurt(), stuck])


func _test_class_steps() -> void:
	section("Flying Splinters and The Empty King")
	await _start(&"frostguard", 3)
	health.invulnerable = true
	var ring: int = 0
	var middle: Vector3 = player.global_position
	for n in 24:
		horde.bodies.hold(spawn_tough(middle + _around(n, 24, 6.0)), 9.0)
	barrier.break_now(&"test")
	await _wait_for(func() -> bool: return _shells() != null, 10)
	await _wait_for(func() -> bool: return _shells() == null, 220)
	await frames(50)
	for index in horde.get_count():
		ring += int(horde.status.has(index, Status.Kind.CHILLED))
	check("splinters reach six meters", ring >= 5, str(ring))
	for n in 3:
		await _start(&"frostguard", 5)
		health.invulnerable = true
		middle = SkillAim.get_ground_point(player, 15.0)
		for m in 10:
			horde.bodies.hold(spawn_tough(middle + _around(m, 10, 7.0)), 9.0)
		player.skills.press(PRIMARY)
		await frames(2)
		check("a fifth one stands in the middle", _shells().places.size() == 5 and _shells().king == 4)
		await _wait_for(func() -> bool: return _shells() == null, 220)
		await frames(2)
		check("he freezes everyone near", ice.count_frozen() >= 7, str(ice.count_frozen()))
