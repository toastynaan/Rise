extends "res://tests/test_harness.gd"
## Tests the job of each newer Blood move, and that each works with all its forms
## on at once. Wounds, tiers and classes are in test_blood.gd.
## Run with: tests/run_all.sh blood_moves

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const MOVES: Array[StringName] = [&"blood_bolt", &"blood_spear", &"blood_whip", &"blood_spikes", &"blood_rain", &"crimson_chains", &"blood_pool", &"blood_scythe", &"blood_burst", &"leech_swarm"]


func _run_tests() -> void:
	await _test_bolt()
	await _test_spear()
	await _test_whip()
	await _test_pool()
	await _test_burst()
	await _test_leech()
	await _test_spikes()
	await _test_chains()
	await _test_scythe()
	await _test_rain()
	await _test_all_forms()


func _test_bolt() -> void:
	section("Blood Bolt")
	await _reset()
	var near: int = spawn_tough(Vector3(-1.5, 0.0, -1.0))
	var wounded: int = spawn_tough(Vector3(3.0, 0.0, -5.0))
	horde.wounds.open(wounded, 5, 0.01)
	await _use(&"blood_bolt", 0, 0, 30)
	check("it goes for the one that bleeds most", _lost(wounded) > 5.0 and _lost(near) < 1.0, "%.1f and %.1f" % [_lost(wounded), _lost(near)])

	await _reset()
	spawn_tough(Vector3(0.0, 0.0, -4.0))
	await _use(&"blood_bolt", 2, 1, 30)
	check("Clot hits its target once, and opens two wounds", horde.wounds.get_count(0) == 2, "%d" % horde.wounds.get_count(0))


func _test_spear() -> void:
	section("Blood Spear")
	await _reset()
	for n in 4:
		spawn_tough(Vector3(0.0, 0.0, -2.0 - 2.0 * n))
	await _use(&"blood_spear", 0, 0, 40)
	check("it pierces one enemy", _count_hurt() == 1, "%d of 4" % _count_hurt())

	await _reset()
	spawn_tough(Vector3(0.0, 0.0, -5.0))
	await _use(&"blood_spear", 2, 1, 50)
	check("all spears of a Volley go for a lone enemy", horde.wounds.get_count(0) == int(player.loadout.find(player.ability_pool.find(&"blood_spear")).value("lances")), "%d wounds" % horde.wounds.get_count(0))


func _test_whip() -> void:
	section("Blood Whip")
	await _reset()
	var close: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -1.6))
	var far: int = spawn_tough(OPEN_GROUND + Vector3(0.6, 0.0, -4.8))
	await _use(&"blood_whip", 0, 0, 30)
	check("its end hits harder", _lost(close) > 1.0 and _lost(far) > _lost(close) * 1.5, "%.1f near, %.1f at its end" % [_lost(close), _lost(far)])


func _test_pool() -> void:
	section("Blood Pool")
	await _reset()
	var foe: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -9.0))
	horde.bodies.hold(foe, 30.0)
	TrainingBuild.set_ability(player, &"blood_pool", 0, 0, 1)
	await frames(40)
	var pools: Array[BloodPoolZone] = _find_pools()
	check("it is closed until somebody is close", pools.size() == 1 and not pools[0].is_open())
	horde.agents.positions[foe] = OPEN_GROUND + Vector3(0.0, 0.0, -2.0)
	await frames(70)
	check("then it opens under the player", pools[0].is_open() and _get_gap(pools[0]) < 0.1, "%.2f m" % _get_gap(pools[0]))
	check("and wounds and slows those in it", _lost(foe) > 1.0 and horde.agents.slows[foe] < 0.9, "%.1f lost, pace %.2f, %.1f m away" % [_lost(foe), horde.agents.slows[foe], horde.get_agent_position(foe).distance_to(player.global_position)])
	Input.action_press("move_forward")
	await frames(50)
	check("it goes where the player goes", player.global_position.distance_to(OPEN_GROUND) > 2.0 and _get_gap(pools[0]) < 0.2, "%.2f m" % _get_gap(pools[0]))
	release_all()
	await place(OPEN_GROUND + Vector3(0.0, 0.0, 12.0))
	await frames(150)
	check("and nothing stays behind", _find_pools().size() == 1 and not pools[0].is_open() and horde.agents.slows[foe] > 0.99)
	remove_abilities()
	await frames(2)
	check("it goes with the ability", _find_pools().is_empty())


func _get_gap(pool: BloodPoolZone) -> float:
	return (pool.global_position - player.global_position).slide(Vector3.UP).length()


func _find_pools() -> Array[BloodPoolZone]:
	var pools: Array[BloodPoolZone] = []
	for node in arena.find_children("*", "Node3D", true, false):
		if node is BloodPoolZone and not node.is_queued_for_deletion():
			pools.append(node)
	return pools


func _test_burst() -> void:
	section("Blood Burst")
	await _reset()
	for n in 3:
		spawn_tough(Vector3(0.0, 0.0, -2.0 - 1.1 * n))
	var apart: int = spawn_tough(Vector3(6.0, 0.0, -2.0))
	await _use(&"blood_burst", 0, 0, 8)
	check("nothing happens at first", _count_hurt() == 0)
	await frames(25)
	check("then one bursts and hurts those beside it", _count_hurt() == 2 and _lost(apart) < 0.5, "%d" % _count_hurt())


func _test_leech() -> void:
	section("Leech Swarm")
	await _reset()
	for n in 4:
		spawn_tough(Vector3(-1.5 + n, 0.0, -3.0))
	await _use(&"leech_swarm", 0, 0, 170)
	check("one leech, one host", _count_hurt() == 1, "%d" % _count_hurt())


func _test_spikes() -> void:
	section("Blood Spikes")
	await _reset()
	for n in 5:
		spawn_tough(Vector3(-6.0 + 3.0 * n, 0.0, -4.0))
	await _use(&"blood_spikes", 0, 0, 40)
	check("three enemies at once, wherever they stand", _count_hurt() == 3, "%d" % _count_hurt())


func _test_chains() -> void:
	section("Crimson Chains")
	await _reset()
	for n in 4:
		spawn_tough(Vector3(2.0 * (n % 2), 0.0, -5.0 - 2.0 * (n / 2)))
	await _use(&"crimson_chains", 0, 0, 3)
	check("the chain has to get there first", _count_hurt() == 0)
	await frames(20)
	check("it holds one enemy", _count_hurt() == 1, "%d caught" % _count_hurt())
	var held: int = 0
	for index in horde.get_count():
		if _lost(index) > 0.5:
			held = index
	var spot: Vector3 = horde.get_agent_position(held)
	var first: float = _lost(held)
	for n in 90:
		horde.agents.positions[held] += Vector3.RIGHT * 0.03
		await physics_frame
	var gone: float = horde.get_agent_position(held).distance_to(spot)
	check("it cannot leave", gone < 1.2, "%.1f m" % gone)
	check("and is hurt all the time", _lost(held) > first * 2.5, "%.1f, then %.1f" % [first, _lost(held)])
	await frames(150)
	check("until the chain lets go", not arena.get_children().any(func(node: Node) -> bool: return node is ChainHook))
	TrainingBuild.set_ability(player, &"crimson_chains", 0, 0, 1)
	await frames(700)
	check("volley after volley goes out", _count_hurt() >= 2 and arena.get_children().any(func(node: Node) -> bool: return node is ChainHook), "%d hurt" % _count_hurt())


func _test_scythe() -> void:
	section("Blood Scythe")
	await _reset()
	var weak: int = spawn_tough(Vector3(0.0, 0.0, -2.0))
	var serial: int = horde.agents.serials[weak]
	spawn_tough(Vector3(0.0, 0.0, -5.0))
	horde.agents.healths[weak] = horde.agents.max_healths[weak] * 0.1
	await _use(&"blood_scythe", 0, 0, 50)
	check("it finishes those who are nearly dead", horde.agents.find(serial) == -1 and horde.get_count() == 1, "%d left" % horde.get_count())
	check("and cuts nobody else", _count_hurt() == 0)


func _test_rain() -> void:
	section("Blood Rain")
	await _reset()
	for n in 6:
		var index: int = spawn_tough(Vector3(1.4 * cos(n), 0.0, -4.0 + 1.4 * sin(n)))
		horde.bodies.hold(index, 5.0)
	await _use(&"blood_rain", 0, 0, 110)
	var wounds: int = 0
	for index in horde.get_count():
		wounds += horde.wounds.get_count(index)
	check("it wounds the whole group", _count_hurt() == 6 and wounds >= 12, "%d hurt, %d wounds" % [_count_hurt(), wounds])


func _test_all_forms() -> void:
	section("All forms at once")
	for id in MOVES:
		await _reset()
		for n in 12:
			var index: int = spawn_tough(Vector3(-2.4 + 1.6 * (n % 4), 0.0, 0.5 - 1.3 * (n / 4)))
			horde.wounds.open(index, 4, 1.0)
		var before: float = player.damage_log.get_amount(id)
		var ability: Ability = TrainingBuild.set_ability(player, id, AbilityTier.Tier.LEGENDARY, 0, 3)
		ability.choose_milestone(ability.definition.get_options(AbilityTier.Tier.RARE, [])[1])
		ability.make_ready()
		await frames(200)
		var dealt: float = player.damage_log.get_amount(id) - before
		check("%s" % id, dealt > 0.0, "%.0f damage" % dealt)
		remove_abilities()


## Uses the move once, without any upgrades, and waits this many ticks.
func _use(id: StringName, tier: int, form: int, ticks: int) -> void:
	var ability: Ability = TrainingBuild.set_ability(player, id, tier, form, 1)
	ability.make_ready()
	await frames(2)
	silence_abilities()
	await frames(ticks)


func _lost(index: int) -> float:
	return horde.agents.max_healths[index] - horde.get_agent_health(index)


func _count_hurt() -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(_lost(index) > 0.5)
	return count


func _reset() -> void:
	release_all()
	remove_abilities()
	await clear_horde()
	await place(OPEN_GROUND)
	health.heal(1000.0)
	# What the last move left behind would wound the next enemies too.
	for node in arena.get_children():
		if node is RainCloud or node is ChainHook or node is BloodPoolZone or node is Leech:
			node.queue_free()
