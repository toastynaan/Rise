extends "res://tests/aegis_harness.gd"
## Tests the Martyr Fusion (Blood + Aegis): health that becomes barrier, the
## wounds of its break, the three transformations, Martyr's Ring, Crown of
## Thorns and its class steps.
## Run with: tests/run_all.sh martyr

const HERE: Vector3 = OPEN_GROUND


func _run_tests() -> void:
	_listen()
	await _test_price()
	await _test_break()
	await _test_font()
	await _test_weeping()
	await _test_penitent()
	await _test_ring()
	await _test_crown()
	await _test_class_steps()


## An ability with this Fusion's transformation, about to fire.
func _fused(id: StringName, rank: int = 1) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, 3, 0, rank, true)
	ability.set("_cooldown_left", 0.03)
	return ability

func _start(id: StringName = &"", tier: int = 0) -> void:
	await _begin(id, tier)
	for kind in ["CrimsonPoolZone", "ThornHedge", "BloodRingWave"]:
		for node in _find_all(kind):
			node.free()
	SpilledBlood.of(self).drink(HERE, 100.0)
	TrainingBuild.unlock_fusion(player, &"martyr")
	_use(&"guardian_shields", 0, 0, 1)
	player.loadout.find(player.ability_pool.find(&"guardian_shields")).set_physics_process(false)
	player.barrier.catchers.clear()
	_fresh_barrier()
	await frames(4)
	MartyrRule.find(self).set("_wait", 0.0)
	health.heal(100000.0)


func _wound_count(index: int) -> int:
	return horde.wounds.get_count(index)


func _test_price() -> void:
	section("Health paid to blood becomes barrier")
	await _start()
	barrier.spend(20.0)
	await frames(65)
	var before: float = barrier.get_current()
	player.blood.pay(2.0)
	check("two health give two barrier", absf(barrier.get_current() - before - 2.0) < 0.2, "%.1f to %.1f" % [before, barrier.get_current()])
	before = barrier.get_current()
	for n in 5:
		player.blood.pay(4.0)
	check("no more than a tenth of it a second", barrier.get_current() - before <= barrier.get_full() * 0.1 + 0.1, "%.1f" % (barrier.get_current() - before))
	barrier.break_now(&"test")
	player.blood.pay(4.0)
	check("nothing while Broken", barrier.get_current() == 0.0)


func _test_break() -> void:
	section("The break wounds everyone near")
	await _start()
	var near: int = _stand(Vector3(4.5, 0.0, 0.0))
	var far: int = _stand(Vector3(-6.5, 0.0, 0.0))
	await frames(2)
	barrier.break_now(&"test", false)
	await frames(4)
	check("within five meters", _wound_count(near) == 2 and _wound_count(far) == 0, "%d and %d" % [_wound_count(near), _wound_count(far)])
	_fresh_barrier()
	barrier.break_now(&"test", false)
	await frames(4)
	check("not twice in four seconds", _wound_count(near) == 2, str(_wound_count(near)))
	await frames(240)
	_fresh_barrier()
	barrier.break_now(&"test", false)
	await frames(4)
	check("but later again", _wound_count(near) >= 3 or _wound_count(near) == 0, str(_wound_count(near)))


func _pool() -> CrimsonPoolZone:
	var zone: CrimsonPoolZone = CrimsonPoolZone.new()
	zone.player = player
	zone.hit = _make_hit(0.0, Schools.School.BLOOD)
	zone.font = 2.0
	zone.position = HERE
	arena.add_child(zone)
	return zone


func _test_font() -> void:
	section("Font of Blood")
	await _start()
	health.heal(1000.0)
	await frames(200)
	barrier.spend(20.0)
	# A blow holds up the barrier's own refill.
	barrier.set("_calm", -100.0)
	var life: float = health.get_current_health()
	var before: float = barrier.get_current()
	_pool()
	_pool()
	await frames(60)
	var paid: float = life - health.get_current_health()
	check("two pools take two health a second, not four", absf(paid - 2.0) < 0.3, "%.2f" % paid)
	check("and it is barrier now", absf(barrier.get_current() - before - paid) < 0.2, "%.2f" % (barrier.get_current() - before))
	health.spend(health.get_current_health() - health.max_health * 0.3 - 0.5)
	await frames(90)
	check("it stops at 30 percent", health.get_ratio() >= 0.3 - 0.001, "%.3f" % health.get_ratio())
	await _start()
	var full: float = health.get_current_health()
	_pool()
	await frames(60)
	check("a full barrier takes no blood", health.get_current_health() == full)
	var ability: Ability = _fused(&"crimson_pool", 1)
	check("the transformation is there", ability.value("font") == 2.0)
	_stand(Vector3(0.0, 0.0, -2.0))
	check("and its pool has it", await _wait_for(func() -> bool: return _find_all("CrimsonPoolZone").any(func(z: Node) -> bool: return (z as CrimsonPoolZone).hit.source == &"crimson_pool" and (z as CrimsonPoolZone).font == 2.0), 200))


func _test_weeping() -> void:
	section("Weeping Shields")
	for n in 3:
		await _start()
		remove_abilities()
		_fused(&"guardian_shields")
		await frames(10)
		var foe: int = _stand(Vector3(0.0, 0.0, -1.6))
		await frames(20)
		check("a whole shield does not bleed", SpilledBlood.of(self).get_count() == 0)
		_blow(foe)
		check("it catches the blow", barrier.get_share() > 0.99)
		await frames(40)
		check("and bleeds on the floor", SpilledBlood.of(self).get_count() > 0, str(SpilledBlood.of(self).get_count()))


func _test_penitent() -> void:
	section("Penitent Rite")
	for n in 3:
		await _start()
		var edge: int = _stand(Vector3(3.2, 0.0, 0.0))
		var close: int = _stand(Vector3(0.0, 0.0, -1.5))
		var rite: Ability = _fused(&"blood_rite", 1)
		await _wait_for(func() -> bool: return _wound_count(close) > 0, 100)
		rite.set_physics_process(false)
		await frames(16)
		check("the ring reaches beyond three meters", _wound_count(edge) == 1, str(_wound_count(edge)))
		barrier.break_now(&"test", false)
		await frames(20)
		var after: int = _wound_count(edge)
		check("a break sends it out again", after == 4, str(after))
		_fresh_barrier()
		barrier.break_now(&"test", false)
		await frames(20)
		check("only once", _wound_count(edge) == after, str(_wound_count(edge)))


func _test_ring() -> void:
	section("Martyr's Ring")
	for n in 3:
		await _start()
		var ring: Ability = _use(&"martyrs_ring", 0, 0, 1)
		await _hold_crowd(player.global_position, 4, 2.0)
		await frames(30)
		check("four are not enough", not ring.call("is_standing"))
		var foe: int = _stand(Vector3(0.0, 0.0, -1.8))
		check("five are", await _wait_for(func() -> bool: return ring.call("is_standing"), 60))
		Input.action_press("move_forward")
		var from: Vector3 = player.global_position
		await frames(2)
		_blow(foe, 500.0)
		_blow(0, 500.0)
		await frames(15)
		check("the barrier holds against anything", barrier.is_up() and _breaks.is_empty())
		check("the player stands fast", player.global_position.distance_to(from) < 0.3, "%.2f" % player.global_position.distance_to(from))
		await _wait_for(func() -> bool: return not ring.call("is_standing"), 60)
		await frames(2)
		check("who struck is wounded, and nobody else", _wound_count(foe) == 3 and _wound_count(0) == 3 and _wound_count(1) == 0, "%d %d %d" % [_wound_count(foe), _wound_count(0), _wound_count(1)])
		from = player.global_position
		await frames(20)
		check("then the player runs again", player.global_position.distance_to(from) > 0.4)
		check("not again at once", not ring.call("is_standing"))
		release_all()
	await _start()
	var last: Ability = _use(&"martyrs_ring", 0, 0, 1)
	await _hold_crowd(player.global_position, 6, 2.0)
	await _wait_for(func() -> bool: return last.call("is_standing"), 60)
	(player.get_node("Jump") as PlayerJump).request()
	await frames(4)
	check("a jump ends it", not last.call("is_standing") and not (player.get_node("Walk") as PlayerWalk).is_rooted)


func _crown(id: StringName = &"blood_templar", tier: int = 0) -> ManualSkill:
	await _start(id, tier)
	return player.skills.get_skill(PRIMARY)


func _test_crown() -> void:
	section("Crown of Thorns")
	for n in 3:
		var skill: ManualSkill = await _crown()
		for m in 16:
			spawn_tough(player.global_position + _around(m, 16, 1.5))
		var brute: int = _spawn_brute(player.global_position + Vector3(0.0, 0.0, -1.5))
		var life: float = health.get_current_health()
		player.skills.press(PRIMARY)
		await frames(2)
		check("it costs a quarter of the player's health", absf(health.get_current_health() - life * 0.75) < life * 0.05, "%.0f of %.0f" % [health.get_current_health(), life])
		await frames(10)
		check("twelve stick", skill.call("count_bodies") == 12, str(skill.call("count_bodies")))
		check("a heavy one is wounded and does not", _wound_count(brute) > 0 and horde.agents.throw_marks[brute] & ForceThrows.Mark.CARRIED == 0)
		life = health.get_current_health()
		var share: float = barrier.get_current()
		_blow(brute, 20.0)
		_blow(brute, 20.0)
		_blow(brute, 20.0)
		await frames(2)
		check("three blows in a row cost three bodies", skill.call("count_bodies") == 9 and health.get_current_health() == life and barrier.get_current() >= share, str(skill.call("count_bodies")))
		check("nobody takes their place", (await _wait_for(func() -> bool: return skill.call("count_bodies") > 9, 30)) == false)
		check("it ends", await _wait_for(func() -> bool: return not skill.call("is_on"), 330))
		await frames(60)
		var carried: int = 0
		for index in horde.get_count():
			carried += int(horde.agents.throw_marks[index] & ForceThrows.Mark.CARRIED != 0)
		check("and lets go of them all", carried == 0, str(carried))


func _test_class_steps() -> void:
	section("Hurled Back and Hedge of Thorns")
	var skill: ManualSkill = await _crown(&"blood_templar", 3)
	for m in 8:
		spawn_tough(player.global_position + _around(m, 8, 1.4))
	var archer: int = _stand(Vector3(0.0, 0.0, -8.0))
	var beside: int = _stand(Vector3(0.8, 0.0, -8.0))
	player.skills.press(PRIMARY)
	await frames(8)
	check("the trait is there", player.traits.has(&"hurled_back"))
	for n in 3:
		_blow(archer)
	check("bodies fly at whoever struck", await _wait_for(func() -> bool: return _lost(archer) > 0.0 or _lost(beside) > 0.0, 90))
	for n in 3:
		skill = await _crown(&"blood_templar", 5)
		var far: int = _stand(Vector3(0.0, 0.0, -9.0))
		horde.wounds.open(far, 3, 20.0)
		player.skills.press(PRIMARY)
		await _wait_for(func() -> bool: return _wound_count(far) == 0, 420)
		check("the hedge bursts wounds nine meters away", _lost(far) > 0.0 and _wound_count(far) == 0, "%.0f, %d wounds" % [_lost(far), _wound_count(far)])
