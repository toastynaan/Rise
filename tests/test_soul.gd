extends "res://tests/void_harness.gd"
## Tests the Soul school: Marked, Fading, executions and bites, the Soul
## count and loosed souls, each ability at every tier and form, the passives,
## the skills and every class step.
## Run with: tests/run_all.sh soul

const ABILITIES: Array[StringName] = [&"spirit_spiral", &"soul_shards", &"soul_devour", &"soul_chains", &"soul_drain"]
const SOUL_PASSIVES: Array[StringName] = [&"soul_feast", &"restless_souls", &"death_knell"]
const _LEFT: Array[String] = ["SpiritDance", "SoulShard", "StuckShards", "GraveShards", "HowlingSkull", "PaleJaw", "SoulChain", "SoulFlights", "SoulDoubles", "PaleReaper", "SoulBell"]

var marks: MarkRules


func _run_tests() -> void:
	await _test_marks()
	await _test_bites()
	await _test_souls()
	await _test_with_necromancy()
	await _test_tiers()
	await _test_spiral()
	await _test_shards()
	await _test_devour()
	await _test_chains()
	await _test_drain()
	await _test_passives()
	await _test_stride()
	await _test_soulreaper()
	await _test_twinsoul()
	await _test_doubles_of_all()


func _clean() -> void:
	for passive in SOUL_PASSIVES:
		player.traits.remove(passive)
	for kind in _LEFT:
		for node in _find_all(kind):
			node.free()
	for enemy in Hits.get_big_enemies(self):
		enemy.queue_free()
	await _reset()
	player.souls.current = 0
	player.damage_log.get("_totals").clear()
	marks = MarkRules.find(self)


## An enemy that stands still, Marked, at a share of its health.
func _spawn_worn(at: Vector3, share: float, is_marked: bool = true, health: float = 100.0) -> int:
	var index: int = spawn_tough(at)
	horde.agents.max_healths[index] = health
	horde.agents.healths[index] = health * share
	horde.bodies.hold(index, 9.0)
	if is_marked:
		marks.mark(index, 30.0)
	return horde.agents.serials[index]


func _spawn_heavy(at: Vector3, share: float = 1.0) -> int:
	var index: int = _spawn_brute(at)
	horde.agents.max_healths[index] = 1000.0
	horde.agents.healths[index] = 1000.0 * share
	horde.bodies.hold(index, 9.0)
	return horde.agents.serials[index]


func _is_alive(serial: int) -> bool:
	return horde.agents.find(serial) != -1


func _health(serial: int) -> float:
	var index: int = horde.agents.find(serial)
	return horde.agents.healths[index] if index != -1 else 0.0


func _count_alive(serials: Array[int]) -> int:
	return serials.filter(_is_alive).size()


## Worn enemies in a ring round a place.
func _spawn_ring(center: Vector3, count: int, radius: float, share: float) -> Array[int]:
	var serials: Array[int] = []
	for n in count:
		serials.append(_spawn_worn(center + _around(n, count, radius), share))
	return serials


func _test_marks() -> void:
	section("Marked and Fading")
	await _clean()
	var low: int = _spawn_worn(Vector3(4, 0, -3), 0.25)
	var high: int = _spawn_worn(Vector3(-4, 0, -3), 0.6)
	var plain: int = _spawn_worn(Vector3(0, 0, -6), 0.1, false)
	await frames(30)
	var find: Callable = func(serial: int) -> int: return horde.agents.find(serial)
	check("a Marked enemy under the line fades", marks.is_fading(find.call(low)) and not marks.is_fading(find.call(high)) and not marks.is_fading(find.call(plain)))
	check("the body is told to turn grey", horde.agents.soul_looks[find.call(low)] >> 22 == 3 and horde.agents.soul_looks[find.call(high)] >> 22 == 1)
	await get_tree().process_frame
	var views: Array[Node] = _find_all("FadingView")
	check("one batch shows the souls", views.size() == 1 and (views[0] as FadingView).get_count() == 1)
	marks.raise_line(find.call(high), 0.9, 1.0)
	check("nothing lifts the line above half", is_equal_approx(marks.get_line(find.call(high)), 0.5) and not marks.is_fading(find.call(high)))
	var heard: Array = []
	var listen: Callable = func(serial: int, _place: Vector3, source: StringName) -> void: heard.append([serial, source])
	marks.executed.connect(listen)
	marks.execute_near(Vector3.ZERO, 12.0, &"test")
	marks.executed.disconnect(listen)
	await frames(2)
	check("an execution takes only the Fading", not _is_alive(low) and _is_alive(high) and _is_alive(plain) and heard == [[low, &"test"]])


func _test_bites() -> void:
	section("Bites")
	await _clean()
	var heavy: int = _spawn_heavy(Vector3(4, 0, -3), 0.2)
	marks.mark(horde.agents.find(heavy), 30.0)
	await frames(2)
	var before: float = _health(heavy)
	marks.execute_near(Vector3(4, 0, -3), 2.0, &"test")
	marks.execute_near(Vector3(4, 0, -3), 2.0, &"test")
	check("a heavy enemy loses 5%, once", absf(before - _health(heavy) - 50.0) < 1.0, "%.1f" % (before - _health(heavy)))
	await frames(185)
	marks.execute_near(Vector3(4, 0, -3), 2.0, &"test")
	check("and again after three seconds", absf(before - _health(heavy) - 100.0) < 2.0, "%.1f" % (before - _health(heavy)))
	var boss: BigEnemy = _add_boss(Vector3(-5, 0, -5))
	await frames(5)
	marks.mark_boss(boss, 60.0)
	var full: float = boss.health.max_health
	var left: float = boss.health.get_current_health()
	marks.bite_boss(boss, &"test")
	check("a boss loses 1%", absf(left - boss.health.get_current_health() - full * 0.01) < full * 0.002)
	player.souls.current = 0
	give(&"soul_shards")
	remove_abilities()
	_use(&"soul_drain", 0, 0, 1).set_physics_process(false)
	boss.take_hit(_make_hit(full * 0.1), Vector3.ZERO)
	check("a Marked boss gives Souls as it bleeds", player.souls.current >= 5, "%d Souls" % player.souls.current)
	boss.health.take_damage(boss.health.get_current_health() - full * 0.004)
	await frames(190)
	marks.bite_boss(boss, &"test", 2.0)
	check("a bite never kills a boss", boss.is_alive())
	boss.queue_free()


func _test_souls() -> void:
	section("Souls")
	await _clean()
	_use(&"soul_drain", 0, 0, 1).set_physics_process(false)
	var ring: Array[int] = _spawn_ring(Vector3(0, 0, -5), 10, 3.0, 0.2)
	await frames(2)
	player.souls.current = 0
	player.souls.set("_kills", -1000)
	marks.execute_near(Vector3(0, 0, -5), 5.0, &"test")
	check("four Souls a second from the Marked", _count_alive(ring) == 0 and player.souls.current == 4, "%d" % player.souls.current)
	await frames(65)
	var heavy: int = _spawn_heavy(Vector3(3, 0, -5))
	marks.mark(horde.agents.find(heavy), 30.0)
	player.souls.current = 0
	horde.damage_agent(horde.agents.find(heavy), _make_hit(5000.0), Vector3.ZERO)
	check("a heavy enemy gives three", player.souls.current == 3, "%d" % player.souls.current)
	player.souls.current = player.souls.capacity
	var far: int = _spawn_worn(Vector3(5, 0, -4), 0.9, false)
	await frames(2)
	player.souls.add(1)
	check("a Soul too many flies out", SoulFlights.of(self).count_loose() == 1)
	var landed: bool = await _wait_for(func() -> bool: return marks.is_marked(horde.agents.find(far)), 200)
	check("it hits one enemy and Marks it", landed and _health(far) < 90.0)
	player.souls.add(40)
	check("ten at once at most", SoulFlights.of(self).count_loose() <= 10)
	player.health.spend(player.health.max_health * 0.5)
	await frames(70)
	var before: float = player.health.get_current_health()
	for n in 50:
		player.souls.heal_trace(5.0)
	var healed: float = player.health.get_current_health() - before
	check("healing stops at 1% a second", healed <= player.health.max_health * 0.0101 and healed > 0.0, "%.2f" % healed)
	player.health.heal(1000.0)


func _test_with_necromancy() -> void:
	section("One count for Soul and Necromancy")
	await _clean()
	_use(&"soul_drain", 0, 0, 1).set_physics_process(false)
	_use(&"raise_warrior", 0, 0, 3)
	var army: ArmySim = ArmySim.find(self)
	var raised: bool = await _wait_for(func() -> bool: return army.get_count() > 0, 300)
	check("the dead are raised", raised)
	player.souls.set("_kills", -1000)
	player.souls.current = 50
	check("raising pays from the same count", player.souls.spend(20) and player.souls.current == 30)
	var prey: int = _spawn_worn(Vector3(8, 0, -8), 0.2)
	await frames(1)
	var before: int = player.souls.current
	marks.execute(horde.agents.find(prey), &"test")
	check("a Marked death fills it again", player.souls.current == before + 1)
	# Someone else may keep the soul.
	var kept: Array[int] = [0]
	var taker: Callable = func(_death: DeathInfo) -> bool:
		kept[0] += 1
		return true
	player.souls.soul_takers.append(taker)
	prey = _spawn_worn(Vector3(8, 0, -8), 0.2)
	await frames(1)
	before = player.souls.current
	marks.execute(horde.agents.find(prey), &"test")
	player.souls.soul_takers.erase(taker)
	check("a taker keeps the soul", kept[0] == 1 and player.souls.current == before)


func _test_tiers() -> void:
	section("Every tier and form")
	for id in ABILITIES:
		var definition: AbilityDefinition = player.ability_pool.find(id)
		var top: int = AbilityTier.Tier.LEGENDARY
		if not definition.get_options(AbilityTier.Tier.MYTHIC, []).is_empty():
			top = AbilityTier.Tier.MYTHIC
		check("%s has the ranks its top tier allows" % id, definition.get_total_ranks() >= AbilityTier.MAX_RANK[top], "%d ranks" % definition.get_total_ranks())
		for tier in top + 1:
			for form in 2:
				if form == 1 and tier < 2:
					continue
				await _clean()
				for n in 12:
					marks.mark(spawn_tough(OPEN_GROUND + _around(n, 12, 2.4 + n % 3)))
				_spawn_ring(OPEN_GROUND, 8, 4.0, 0.2)
				_spawn_heavy(OPEN_GROUND + Vector3(3, 0, -3))
				_use(id, tier, form, 3)
				var dealt: bool = await _wait_for(func() -> bool: return player.damage_log.get_amount(id) > 0.0, 200)
				await frames(40)
				check("%s, tier %d, form %d" % [id, tier, form], dealt and _is_everybody_safe(), "%.0f damage" % player.damage_log.get_amount(id))


func _test_spiral() -> void:
	section("Spirit Spiral")
	await _clean()
	for n in 24:
		_spawn_worn(OPEN_GROUND + _around(n, 24, 1.5 + (n % 4) * 1.2), 0.04, false)
	_use(&"spirit_spiral", 4, 1, 1)
	var most: Array[int] = [0]
	await _wait_for(func() -> bool:
		most[0] = maxi(most[0], SpiritDance.of(self).count())
		return most[0] >= 6, 200)
	check("the dead join the procession", most[0] >= 6 and most[0] <= 12, "%d spirits" % most[0])
	await _clean()
	var heavy: int = _spawn_heavy(OPEN_GROUND + Vector3(0, 0, -6.8))
	_use(&"spirit_spiral", 1, 0, 1).set("_values", {"spirits": 2.0, "damage": 5.0, "reach": 7.0, "life": 0.5, "turns": 0.0, "size": 0.2, "dive": 2.0, "cooldown": 9.0})
	await frames(140)
	check("both spirits dive at the tough one", 1000.0 - _health(heavy) >= 18.0, "%.0f damage" % (1000.0 - _health(heavy)))


func _test_shards() -> void:
	section("Soul Shards")
	await _clean()
	var heavy: int = _spawn_heavy(Vector3(0, 0, -3))
	var shards: Ability = _use(&"soul_shards", 3, 1, 3)
	var tore: bool = await _wait_for(func() -> bool:
		var index: int = horde.agents.find(heavy)
		return index != -1 and StuckShards.of(self).get_count(Foe.from_swarm(horde, index)) >= 4, 500)
	check("shards stick in a heavy enemy", tore)
	await _clean()
	_hold_crowd(Vector3(0, 0, -5), 20, 3.0)
	shards = _use(&"soul_shards", 4, 0, 1)
	player.souls.current = 50
	var seen: Array[int] = [0]
	await _wait_for(func() -> bool:
		seen[0] = maxi(seen[0], _find_all("SoulShard").size())
		return seen[0] >= 10, 700)
	check("the fifth volley is a Requiem", seen[0] >= 10, "%d in the air" % seen[0])
	await _clean()
	shards = _use(&"soul_shards", 5, 0, 1)
	shards.set("_cooldown_left", 100.0)
	await frames(10)
	var ring: Array[int] = _spawn_ring(Vector3(0, 0, -4), 12, 4.0, 0.25)
	var done: bool = await _wait_for(func() -> bool: return _count_alive(ring) == 0, 200)
	check("the graves take whoever fades", done, "%d left" % _count_alive(ring))
	remove_abilities()
	await frames(2)
	check("and go with the ability", _find_all("GraveShards").is_empty())


func _test_devour() -> void:
	section("Soul Devour")
	await _clean()
	var ring: Array[int] = _spawn_ring(OPEN_GROUND, 12, 4.0, 0.2)
	var fresh: int = _spawn_worn(OPEN_GROUND + Vector3(6, 0, 0), 0.9)
	var plain: int = _spawn_worn(OPEN_GROUND + Vector3(-6, 0, 0), 0.1, false)
	_use(&"soul_devour", 0, 0, 1)
	await frames(20)
	check("it takes the Fading, hurts the Marked, leaves the rest", _count_alive(ring) == 0 and _is_alive(fresh) and _health(fresh) < 90.0 and is_equal_approx(_health(plain), 10.0))
	await _clean()
	_use(&"soul_devour", 2, 1, 1)
	await frames(3)
	check("Gluttony lifts the line for all", is_equal_approx(marks.line, 0.375), "%.3f" % marks.line)
	TrainingBuild.set_ability(player, &"soul_devour", 5, 1, 35)
	await frames(3)
	check("but never above half", is_equal_approx(marks.line, 0.5), "%.3f" % marks.line)
	await _clean()
	var far: int = _spawn_worn(OPEN_GROUND + Vector3(0, 0, -7.6), 0.9)
	_spawn_ring(OPEN_GROUND, 8, 3.0, 0.2)
	_use(&"soul_devour", 2, 0, 1)
	await _wait_for(func() -> bool: return _health(far) < 60.0, 150)
	check("the skull goes for the toughest", _health(far) < 60.0, "%.0f left" % _health(far))
	await _clean()
	var devour: Ability = _use(&"soul_devour", 3, 0, 1)
	devour.set("_cooldown_left", 100.0)
	ring = _spawn_ring(OPEN_GROUND, 11, 4.0, 0.2)
	await frames(2)
	devour.set("_cooldown_left", 0.01)
	await frames(4)
	var late: Array[int] = _spawn_ring(OPEN_GROUND, 4, 5.0, 0.2)
	await frames(60)
	check("a second devour follows a big one", _count_alive(ring) == 0 and _count_alive(late) == 0)
	await _clean()
	var heavy: int = _spawn_heavy(OPEN_GROUND + Vector3(4, 0, -2))
	marks.mark(horde.agents.find(heavy), 30.0)
	_use(&"soul_devour", 4, 0, 1)
	await frames(20)
	check("The Maw bites for double", 1000.0 - _health(heavy) >= 100.0, "%.0f" % (1000.0 - _health(heavy)))
	await _clean()
	devour = _use(&"soul_devour", 5, 0, 1)
	devour.set("_cooldown_left", 100.0)
	devour.set("_takes_world", true)
	var camera: Camera3D = arena.get_viewport().get_camera_3d()
	var ahead: Vector3 = RiftSpots.flat(-camera.global_basis.z).normalized() * 13.0
	var distant: int = _spawn_worn(OPEN_GROUND + ahead, 0.2)
	await frames(5)
	devour.set("_cooldown_left", 0.01)
	await frames(10)
	check("World Eater takes all in sight", not _is_alive(distant))


func _test_chains() -> void:
	section("Soul Chains")
	await _clean()
	var heavy: int = _spawn_heavy(Vector3(0, 0, -4))
	for n in 10:
		_spawn_worn(Vector3(0, 0, -4) + _around(n, 10, 2.5), 1.0, false, 400.0)
	_use(&"soul_chains", 1, 0, 1)
	await _wait_for(func() -> bool: return not _find_all("SoulChain").is_empty(), 60)
	await frames(3)
	var chain: SoulChain = _find_all("SoulChain")[0]
	check("it takes the tough one and five more", chain.anchor.get_key() == heavy and chain.get_prisoners().size() == 5)
	var before: float = _health(heavy)
	var victim: Foe = chain.get_prisoners()[0]
	victim.strike(_make_hit(90.0), Vector3.ZERO)
	await frames(3)
	check("a third reaches the others", absf(before - _health(heavy) - 30.0) < 1.5, "%.1f" % (before - _health(heavy)))
	await frames(10)
	check("and is not shared again", absf(before - _health(heavy) - 30.0) < 1.5)
	victim.strike(_make_hit(4000.0), Vector3.ZERO)
	await frames(3)
	check("the shackle snaps shut on another", chain.get_prisoners().size() == 5 and chain.snaps_left < 5)
	await _clean()
	heavy = _spawn_heavy(Vector3(0, 0, -4))
	for n in 10:
		spawn_tough(Vector3(0, 0, -4) + _around(n, 10, 4.0))
	_use(&"soul_chains", 2, 1, 1)
	await _wait_for(func() -> bool: return not _find_all("SoulChain").is_empty(), 60)
	await frames(100)
	chain = _find_all("SoulChain")[0]
	var furthest: float = 0.0
	for foe in chain.get_prisoners():
		furthest = maxf(furthest, RiftSpots.flat_distance(foe.get_position(), chain.anchor.get_position()))
	check("Dead Weight holds them within 3 m", furthest <= 3.3 and chain.get_prisoners().size() == 5, "%.1f m" % furthest)
	await _clean()
	heavy = _spawn_heavy(Vector3(-4, 0, -4))
	for n in 8:
		_spawn_worn(Vector3(-4, 0, -4) + _around(n, 8, 2.0), 1.0, false)
	var next: int = _spawn_heavy(Vector3(5, 0, -4))
	horde.agents.healths[horde.agents.find(next)] = 900.0
	_use(&"soul_chains", 3, 0, 1)
	await _wait_for(func() -> bool: return not _find_all("SoulChain").is_empty(), 60)
	chain = _find_all("SoulChain")[0]
	# Straight to death, so that nothing is shared.
	var last: HitInfo = _make_hit(5000.0)
	last.is_secondary = true
	horde.damage_agent(horde.agents.find(heavy), last, Vector3.ZERO)
	await frames(25)
	var near: int = 0
	for foe in chain.get_prisoners():
		near += int(RiftSpots.flat_distance(foe.get_position(), Vector3(5, 0, -4)) < 3.5)
	check("the chain drags them to the next tough one", chain.anchor.get_key() == next and near >= 4, "%d near" % near)
	await _clean()
	heavy = _spawn_heavy(Vector3(0, 0, -4))
	var ring: Array[int] = []
	for n in 5:
		ring.append(_spawn_worn(Vector3(0, 0, -4) + _around(n, 5, 2.0), 1.0, true, 2000.0))
	_use(&"soul_chains", 4, 0, 1)
	await _wait_for(func() -> bool: return not _find_all("SoulChain").is_empty(), 60)
	await frames(3)
	horde.agents.healths[horde.agents.find(ring[0])] = 100.0
	marks.execute(horde.agents.find(ring[0]), &"test")
	await frames(4)
	check("One Fate takes them all and bites the tough one", _count_alive(ring) == 0 and _is_alive(heavy) and _health(heavy) <= 960.0, "%d left, %.0f" % [_count_alive(ring), _health(heavy)])


func _test_drain() -> void:
	section("Soul Drain")
	await _clean()
	await _hold_crowd(Vector3(0, 0, 0), 10, 2.0)
	var drain: Ability = _use(&"soul_drain", 0, 0, 1)
	await frames(10)
	check("three threads", drain.get_thread_count() == 3 and SoulThreads.of(self).get_count() == 3)
	await place(Vector3(0, 0, 25))
	await frames(30)
	check("they snap out of reach", drain.get_thread_count() == 0)
	await _clean()
	await _hold_crowd(Vector3(0, 0, 0), 10, 2.0)
	drain = _use(&"soul_drain", 2, 0, 1)
	player.souls.current = 0
	player.souls.set("_trickle_wait", -100.0)
	await frames(130)
	check("Siphon pulls Souls from the living", player.souls.current >= 3, "%d" % player.souls.current)
	await _clean()
	var heavy: int = _spawn_heavy(OPEN_GROUND + Vector3(0, 0, -3))
	var tough: int = horde.agents.serials[spawn_tough(OPEN_GROUND + Vector3(2, 0, -3))]
	horde.bodies.hold(horde.agents.find(tough), 9.0)
	drain = _use(&"soul_drain", 4, 0, 1)
	var ripped: bool = await _wait_for(func() -> bool: return not _is_alive(tough), 290)
	check("The Long Pull rips a soul out", ripped and _is_alive(heavy))


func _test_passives() -> void:
	section("Passives")
	await _clean()
	_use(&"soul_drain", 0, 0, 1).set_physics_process(false)
	give(&"soul_feast")
	player.souls.set("_kills", -1000)
	await frames(65)
	_spawn_ring(Vector3(0, 0, -5), 10, 3.0, 0.2)
	await frames(1)
	player.souls.current = 0
	marks.execute_near(Vector3(0, 0, -5), 5.0, &"test")
	check("Soul Feast: eight a second", player.souls.current == 8, "%d" % player.souls.current)
	await _clean()
	_use(&"soul_drain", 0, 0, 1).set_physics_process(false)
	give(&"restless_souls")
	await frames(3)
	var passed: Array[int] = []
	for n in 6:
		passed.append(_spawn_worn(OPEN_GROUND + Vector3(0, 0, -2 - n * 1.2), 1.0, false))
	var dead: int = _spawn_worn(OPEN_GROUND + Vector3(0, 0, -11), 0.2)
	await frames(2)
	marks.execute(horde.agents.find(dead), &"test")
	await frames(170)
	var count: int = passed.filter(func(serial: int) -> bool: return marks.is_marked(horde.agents.find(serial))).size()
	check("Restless Souls Mark whom they pass", count >= 4, "%d of 6" % count)
	await _clean()
	give(&"death_knell")
	await frames(3)
	var heavy: int = _spawn_heavy(Vector3(0, 0, -5))
	marks.mark(horde.agents.find(heavy))
	var full: int = _spawn_worn(Vector3(5, 0, -5), 1.0)
	var low: int = _spawn_worn(Vector3(-5, 0, -5), 0.2)
	await frames(2)
	horde.damage_agent(horde.agents.find(heavy), _make_hit(9000.0), Vector3.ZERO)
	await frames(4)
	check("Death Knell takes a third but never kills", absf(_health(full) - 66.7) < 1.0 and is_equal_approx(_health(low), 1.0), "%.1f and %.1f" % [_health(full), _health(low)])


func _test_stride() -> void:
	section("Reaper's Stride")
	await _clean()
	TrainingBuild.set_class(player, &"soulreaper", 0)
	for n in 3:
		await clear_horde()
		await place(Vector3(0, 0, 12))
		player.skills.get_skill(MOVEMENT).make_ready()
		await frames(5)
		var way: Vector3 = player.get_facing_direction()
		var lane: Array[int] = []
		if n > 0:
			for k in 5:
				lane.append(_spawn_worn(player.global_position + way * (2.0 + k * 1.1), 0.2))
			await frames(2)
		var from: Vector3 = player.global_position
		player.skills.get_skill(MOVEMENT).press()
		await frames(50)
		var ran: float = RiftSpots.flat_distance(from, player.global_position)
		if n == 0:
			check("a dash of about 7 m", ran > 6.0 and ran < 9.0, "%.1f m" % ran)
		else:
			check("a lane of Fading carries further (%d)" % n, ran > 10.0 and ran < 16.0 and _count_alive(lane) == 0, "%.1f m, %d left" % [ran, _count_alive(lane)])


func _test_soulreaper() -> void:
	section("Soulreaper")
	await _clean()
	TrainingBuild.set_class(player, &"soulreaper", 0)
	await frames(3)
	var ring: Array[int] = _spawn_ring(Vector3(12, 0, 3), 10, 2.0, 0.2)
	var close: Array[int] = _spawn_ring(OPEN_GROUND, 4, 3.0, 0.2)
	await frames(2)
	marks.execute_near(Vector3(12, 0, 3), 4.0, &"test")
	await frames(3)
	check("The Toll follows the tenth execution", _count_alive(ring) == 0 and _count_alive(close) == 0)
	await _clean()
	TrainingBuild.set_class(player, &"soulreaper", 1)
	await frames(3)
	var both: int = _spawn_worn(Vector3(3, 0, -3), 0.38)
	var one: int = _spawn_worn(Vector3(-3, 0, -3), 0.38)
	horde.status.apply(horde.agents.find(both), Status.Kind.CHILLED, 5.0, 0.2)
	await frames(2)
	check("Weary Flesh", marks.is_fading(horde.agents.find(both)) and not marks.is_fading(horde.agents.find(one)))
	for tier in [0, 2, 3, 4]:
		await _clean()
		TrainingBuild.set_class(player, &"soulreaper", tier)
		var skill: ManualSkill = player.skills.get_skill(PRIMARY)
		skill.make_ready()
		ring = _spawn_ring(OPEN_GROUND, 12, 4.0, 0.2)
		var ahead: int = _spawn_worn(OPEN_GROUND + SkillAim.get_flat_direction(player) * 12.0, 0.2)
		await frames(2)
		skill.press()
		var loose: int = SoulFlights.of(self).count_loose()
		var wait: float = skill.get("_cooldown_left")
		await frames(4)
		check("Reap at tier %d" % tier, _count_alive(ring) == 0 and _is_alive(ahead) == (tier < 4) and (wait <= 2.0) == (tier >= 2) and (loose == 10) == (tier >= 3), "%.1f s, %d loose" % [wait, loose])
	await _clean()
	TrainingBuild.set_class(player, &"soulreaper", 5)
	ring = _spawn_ring(Vector3(10, 0, 3), 6, 2.0, 0.2)
	await frames(100)
	var early: int = _count_alive(ring)
	await frames(40)
	check("Death's Due after two seconds", early == 6 and _count_alive(ring) == 0, "%d then %d" % [early, _count_alive(ring)])


func _test_twinsoul() -> void:
	section("Twinsoul")
	await _clean()
	TrainingBuild.set_class(player, &"twinsoul", 2)
	await frames(200)
	var doubles: SoulDoubles = SoulDoubles.of(self)
	check("the echo is there", doubles.get_echo_place().is_finite() and doubles.get_places().is_empty())
	await place(OPEN_GROUND + Vector3(8, 0, 0))
	await frames(30)
	var echo: Vector3 = doubles.get_echo_place()
	check("three seconds behind", RiftSpots.flat_distance(echo, OPEN_GROUND) < 1.0, "%s" % echo)
	var struck: int = spawn_tough(OPEN_GROUND + Vector3(-9, 0, 0))
	var burn: HitInfo = _make_hit(1.0, Schools.School.FROST)
	burn.status = Status.Kind.CHILLED
	burn.status_time = 4.0
	burn.status_power = 0.4
	horde.damage_agent(struck, burn, Vector3.ZERO)
	var touched: int = _spawn_worn(echo + Vector3(0.6, 0, 0), 0.6, false)
	horde.damage_agent(horde.agents.find(touched), _make_hit(1.0), Vector3.ZERO)
	await frames(8)
	var index: int = horde.agents.find(touched)
	check("it Marks and leaves the borrowed curse", index != -1 and marks.is_marked(index) and horde.status.has(index, Status.Kind.CHILLED))
	check("Crossfire: Fading at half", index != -1 and is_equal_approx(marks.get_line(index), 0.5))
	for tier in [2, 3, 4, 5]:
		await _clean()
		TrainingBuild.clear_class(player)
		await place(OPEN_GROUND + Vector3(0, 0, -9))
		TrainingBuild.set_class(player, &"twinsoul", tier)
		await frames(190)
		doubles = SoulDoubles.of(self)
		await place(OPEN_GROUND)
		await frames(5)
		player.skills.get_skill(PRIMARY).make_ready()
		player.skills.get_skill(PRIMARY).press()
		var places: PackedVector3Array = doubles.get_places()
		var wanted: int = [1, 1, 2, 3][tier - 2]
		check("doubles at tier %d" % tier, places.size() == wanted and RiftSpots.flat_distance(places[0], OPEN_GROUND + Vector3(0, 0, -9)) < 1.0, "%d" % places.size())
		var enemy: int = horde.agents.serials[spawn_tough(OPEN_GROUND + Vector3(0, 0, -13))]
		horde.bodies.hold(horde.agents.find(enemy), 9.0)
		_use(&"soul_shards", 0, 0, 1).set("_values", {"damage": 10.0, "bolts": 1.0, "range": 13.0, "burst": 0.9, "speed": 22.0, "cooldown": 1.0, "pierce": 1.0})
		spawn_tough(OPEN_GROUND + Vector3(0, 0, 5))
		var before: float = _health(enemy)
		await frames(90)
		check("they fire too", _health(enemy) < before, "%.0f damage" % (before - _health(enemy)))
		if tier != 3:
			continue
		remove_abilities()
		var lane: Array[int] = [_spawn_worn(OPEN_GROUND + Vector3(0, 0, -5), 0.2), _spawn_worn(OPEN_GROUND + Vector3(0, 0, -3), 0.2)]
		var gone: bool = await _wait_for(func() -> bool: return _count_alive(lane) == 0 and doubles.get_places().is_empty(), 650)
		check("The Way Back executes on its way", gone)


## Every ability of every school fired by a double. Nothing may break, and
## the player must not move or heal.
func _test_doubles_of_all() -> void:
	section("Doubles of every school")
	var broken: PackedStringArray = PackedStringArray()
	for definition in player.ability_pool.abilities:
		if definition.kind != AbilityDefinition.Kind.AUTO or definition.school == Schools.School.NECROMANCY or definition.fusion != &"":
			continue
		await _clean()
		await _hold_crowd(Vector3(0, 0, -6), 10, 2.0)
		var ability: Ability = _use(definition.id, 4, 0, 5)
		if ability == null:
			continue
		var here: Vector3 = player.global_position
		var health: float = player.health.get_current_health()
		SoulDoubles.of(self).plant(Vector3(0, 0, -3), 8.0)
		for n in 3:
			player.offense.report_fired(ability)
			await frames(6)
		if player.global_position.distance_to(here) > 0.01 or player.offense.double_share != 0.0 or player.health.get_current_health() != health:
			broken.append(definition.id)
		await frames(20)
	check("they all leave the player alone", broken.is_empty(), ", ".join(broken))
