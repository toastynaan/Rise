extends "res://tests/test_harness.gd"
## Tests the Spirit of Winter Fusion (Frost + Soul): the white wolf, where it
## runs, how it grows and hunts, the three transformations, Howl, Winter Ride
## and the class line.
## Run with: tests/run_all.sh spirit_of_winter

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const BRUTE: int = 1

var ice: IceRules
var marks: MarkRules


func _run_tests() -> void:
	ice = IceRules.find(self)
	marks = MarkRules.find(self)
	await _test_rule()
	await _test_place()
	await _test_hunt()
	await _test_fetch()
	await _test_snow_pack()
	await _test_shackles()
	await _test_howl()
	await _test_ride()
	await _test_safety()
	await _test_class_line()


func _test_rule() -> void:
	section("The cold dead call the wolf")
	await _reset()
	_die_iced(false, true)
	_die_iced(true, false)
	await frames(5)
	check("only Marked, or only Frozen, calls nobody", SpiritWolf.find(arena) == null)
	# Souls come only with a Soul card. The trickle would confuse the count.
	_take(&"soul_chains", 0)
	player.souls.trickle_interval = 0.0
	player.souls.current = 5
	var souls: int = player.souls.current
	_die_iced(true, true)
	await _until(func() -> bool: return SpiritWolf.find(arena) != null, 20)
	var wolf: SpiritWolf = SpiritWolf.find(arena)
	check("both calls the Spirit", wolf != null)
	await _until(func() -> bool: return player.souls.current > souls, 200)
	check("the Soul still comes", player.souls.current > souls)
	player.souls.trickle_interval = 2.0
	remove_abilities()
	wolf.time_left = 3.0
	_die_iced(true, true)
	await frames(4)
	check("another one makes it stay and grow", wolf.time_left > 14.0 and wolf.size_goal > 1.05 and _count_wolves() == 1)
	for n in 40:
		wolf.feed()
	await frames(100)
	check("three times its first size at most", is_equal_approx(wolf.size, 3.0), str(wolf.size))
	wolf.time_left = 0.1
	await _until(func() -> bool: return SpiritWolf.find(arena) == null, 200)
	check("it goes when its time is over", SpiritWolf.find(arena) == null)


func _test_place() -> void:
	section("It keeps to the far side")
	await _reset()
	_add_row(24)
	SpiritWolf.call_to(player, OPEN_GROUND + Vector3(0.0, 0.0, -8.0))
	var wolf: SpiritWolf = SpiritWolf.find(arena)
	var counts: Dictionary = {"far": 0, "all": 0, "max": 0.0, "near": INF}
	await frames(60)
	for n in 300:
		await frames(1)
		var gap: Vector3 = RiftSpots.flat(wolf.place - player.global_position)
		counts["all"] += 1
		counts["far"] += 1 if gap.z < -4.0 else 0
		counts["max"] = maxf(counts["max"], gap.length())
		counts["near"] = minf(counts["near"], gap.length())
	check("beyond the crowd", counts["far"] > counts["all"] * 0.8, "%d of %d ticks" % [counts["far"], counts["all"]])
	check("at most 15 m away", counts["max"] <= 15.5, "%.1f m" % counts["max"])
	check("never at the player", counts["near"] > 2.0, "%.1f m" % counts["near"])
	var touched: int = 0
	for n in horde.get_count():
		if marks.is_marked(n) and ice.is_chilled(n):
			touched += 1
	check("those it runs past are Chilled and Marked", touched >= 5, str(touched))
	wolf.queue_free()


func _test_hunt() -> void:
	section("It leaps")
	for round_number in 3:
		await _reset()
		var fading: Foe = _add_fading(OPEN_GROUND + Vector3(1.0, 0.0, -7.0))
		var healthy: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(-1.0, 0.0, -7.0)))
		SpiritWolf.call_to(player, OPEN_GROUND + Vector3(0.0, 0.0, -9.0))
		await _until(func() -> bool: return not fading.is_alive(), 200)
		check("at a Fading one, and takes it", not fading.is_alive() and healthy.is_alive())
	await _reset()
	var brute: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -7.0), BRUTE))
	SpiritWolf.call_to(player, OPEN_GROUND + Vector3(0.0, 0.0, -9.0))
	await _until(func() -> bool: return brute.get_health_share() < 0.955, 300)
	check("it bites a tough one", brute.get_health_share() < 0.955 and brute.is_alive())
	SpiritWolf.find(arena).free()
	await clear_horde()
	var knight: BigEnemy = _add_knight(OPEN_GROUND + Vector3(0.0, 0.0, -8.0))
	SpiritWolf.call_to(player, OPEN_GROUND + Vector3(0.0, 0.0, -10.0))
	await _until(func() -> bool: return knight.health.get_ratio() < 0.99, 300)
	check("and a boss", knight.health.get_ratio() < 0.99)
	knight.free()


func _test_fetch() -> void:
	section("Fetch")
	await _reset()
	var foes: Array[Foe] = _add_row(6)
	_take(&"water_bolt", 3)
	await _until(func() -> bool: return not _get_fetched().is_empty(), 300)
	remove_abilities()
	var shard: FrostShard = _get_fetched()[0]
	await _until(func() -> bool: return shard.fetch.is_back, 200)
	check("with no Spirit a shard turns back", shard.fetch.is_back and not shard.fetch.was_caught)
	await _until(func() -> bool: return _get_fetched().is_empty(), 200)
	check("and ends at the player", _get_fetched().is_empty() and shard.position.distance_to(player.global_position) < 2.5, "%.1f m" % shard.position.distance_to(player.global_position))
	check("it hurt the crowd", foes.any(func(foe: Foe) -> bool: return foe.get_health_share() < 1.0))
	SpiritWolf.call_to(player, OPEN_GROUND + Vector3(0.0, 0.0, -9.0))
	_take(&"water_bolt", 3)
	var caught: Array[bool] = [false]
	await _until(func() -> bool:
		for one in _get_fetched():
			caught[0] = caught[0] or one.fetch.was_caught
		return caught[0], 500)
	check("the Spirit catches one", caught[0])
	remove_abilities()


func _test_snow_pack() -> void:
	section("Snow Pack")
	await _reset()
	var foes: Array[Foe] = _add_row(12)
	_take(&"spirit_spiral", 3)
	await _until(func() -> bool: return SnowPack.of(player).count() > 0, 500)
	check("spirits end as small wolves", SnowPack.of(player).count() > 0)
	remove_abilities()
	var before: float = _sum_health(foes)
	await frames(150)
	check("with no Spirit they hunt too", _sum_health(foes) < before)
	for n in 20:
		SnowPack.of(player).join(OPEN_GROUND)
	check("twelve at most", SnowPack.of(player).count() == 12)
	await _until(func() -> bool: return SnowPack.of(player).count() == 0, 700)
	check("gone after six seconds", SnowPack.of(player).count() == 0)


func _test_shackles() -> void:
	section("Frozen Shackles")
	await _reset()
	var brute: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -6.0), BRUTE))
	for n in 5:
		_spawn_still(OPEN_GROUND + Vector3(n - 2.0, 0.0, -8.0))
	_take(&"soul_chains", 3)
	await _until(func() -> bool: return _find("SoulChain") != null, 300)
	remove_abilities()
	var chain: SoulChain = _find("SoulChain")
	await frames(20)
	check("nobody Frozen, no weight", not ice.is_chilled(brute.get_index()))
	for n in 3:
		ice.freeze(chain.get_prisoners()[n].get_index(), 4.0)
	await frames(20)
	var share: float = horde.agents.status_powers[brute.get_index() * Status.COUNT + Status.Kind.CHILLED]
	check("three Frozen ones slow the anchor by 30%", is_equal_approx(share, 0.3), "%.2f" % share)
	chain.free()


func _test_howl() -> void:
	section("Howl")
	for round_number in 3:
		await _reset()
		var fading: Foe = _add_fading(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
		var healthy: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.6, 0.0, -5.0)))
		var behind: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -13.0)))
		if round_number > 0:
			SpiritWolf.call_to(player, OPEN_GROUND + Vector3(0.0, 0.0, -9.0))._leap_wait = 99.0
		_take(&"howl", 0)
		await _until(func() -> bool: return _find("HowlWave") != null, 300)
		remove_abilities()
		await frames(60)
		check("%s: a Fading one dies, another is Chilled and Marked" % ("a pale one" if round_number == 0 else "the Spirit"), not fading.is_alive() and healthy.get_health_share() < 1.0 and ice.is_chilled(healthy.get_index()) and marks.is_marked(healthy.get_index()), "%s, %.2f, %s, %s" % [fading.is_alive(), healthy.get_health_share(), ice.is_chilled(healthy.get_index()), marks.is_marked(healthy.get_index())])
		check("who stands behind the wolf is spared", behind.get_health_share() == 1.0)
		if round_number == 0:
			await _until(func() -> bool: return _count_wolves() == 0, 100)
			check("the pale one goes", _count_wolves() == 0)


func _test_ride() -> void:
	section("Winter Ride")
	TrainingBuild.set_class(player, &"winter_huntsman", 1)
	for round_number in 3:
		await _reset_field()
		if round_number > 0:
			SpiritWolf.call_to(player, OPEN_GROUND + Vector3(0.0, 0.0, -9.0))
		var in_way: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -9.0)))
		var brute: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.6, 0.0, -12.0), BRUTE))
		await _press()
		var skill: ManualSkill = player.skills.get_skill(0)
		await _until(func() -> bool: return skill.is_riding(), 60)
		var from: Vector3 = player.global_position
		var top: float = 0.0
		var iced: Array[bool] = [false, false]
		while skill.is_riding() and top < 400.0:
			top += 1.0
			await frames(1)
			iced[0] = iced[0] or (in_way.is_alive() and ice.is_frozen(in_way.get_index()))
			iced[1] = iced[1] or (brute.is_alive() and ice.is_brittle(brute.get_index()))
		check("it lasts three seconds", absf(top - 180.0) < 6.0, "%d ticks" % top)
		check("and goes far", from.distance_to(player.global_position) > 15.0, "%.0f m" % from.distance_to(player.global_position))
		check("a normal one in the way is Frozen, a tough one Brittle", iced[0] and iced[1], str(iced))
		check("the rider is on the floor again", (player.get_node("VisualRoot") as Node3D).position.y == 0.0 and player.get_horizontal_speed() < 8.0)
	await frames(60)
	check("the Spirit stays", SpiritWolf.find(arena) != null)


func _test_safety() -> void:
	section("Who can hurt the rider")
	TrainingBuild.set_class(player, &"winter_huntsman", 1)
	for type: int in [0, BRUTE]:
		await _reset_field()
		await _press()
		var skill: ManualSkill = player.skills.get_skill(0)
		await _until(func() -> bool: return skill.is_riding(), 60)
		player.health.heal(9999.0)
		player.health.invulnerable = false
		# They keep up with the rider, and none of them may freeze.
		while skill.is_riding():
			await clear_horde()
			for n in 3:
				var index: int = _spawn_still(player.global_position + Vector3(n * 0.8 - 0.8, 0.0, -3.2), type)
				horde.agents.attack_cooldowns[index] = 0.0
				horde.agents.thaw_ticks[index] = Engine.get_physics_frames() + 999
			await frames(20)
		player.health.invulnerable = true
		var is_hurt: bool = player.health.get_ratio() < 1.0
		check("tough ones can" if type == BRUTE else "normal ones cannot", is_hurt == (type == BRUTE), "%.2f" % player.health.get_ratio())
		player.health.heal(9999.0)


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"winter_huntsman", 5)
	await _press()
	var skill: ManualSkill = player.skills.get_skill(0)
	await _until(func() -> bool: return skill.is_riding(), 60)
	await frames(5)
	check("Epic: six small wolves run along", SnowPack.of(player).count() == 6)
	skill._left = 0.3
	await frames(10)
	var frozen: Foe = _foe(_spawn_still(player.global_position + Vector3(6.0, 0.0, 6.0)))
	ice.freeze(frozen.get_index(), 5.0)
	var fading: Foe = _add_fading(player.global_position + Vector3(-6.0, 0.0, 6.0))
	await _until(func() -> bool: return _find("HowlWave") != null, 100)
	check("Mythic: a howl all round", _find("HowlWave") != null and (_find("HowlWave") as HowlWave).is_round)
	await frames(60)
	check("the ice breaks and the Fading die", not fading.is_alive() and frozen.get_health_share() < 1.0 and (not frozen.is_alive() or not ice.is_frozen(frozen.get_index())))
	await frames(60)
	check("the Spirit is at its full size", SpiritWolf.find(arena) != null and SpiritWolf.find(arena).size > 2.5)
	TrainingBuild.clear_class(player)


func _die_iced(is_marked: bool, is_frozen: bool) -> void:
	var index: int = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -6.0))
	if is_marked:
		marks.mark(index, 9.0)
	if is_frozen:
		ice.freeze(index, 5.0)
	_hit(_foe(index), TOUGH * 9.0)


func _add_fading(at: Vector3) -> Foe:
	var foe: Foe = _foe(_spawn_still(at))
	horde.agents.healths[foe.get_index()] = TOUGH * 0.05
	marks.mark(foe.get_index(), 30.0)
	return foe


func _get_fetched() -> Array[FrostShard]:
	return FrostShards.find(arena).get_all().filter(func(shard: FrostShard) -> bool: return shard.fetch != null)


func _sum_health(foes: Array[Foe]) -> float:
	var total: float = 0.0
	for foe in foes:
		total += foe.get_health_share()
	return total


func _count_wolves() -> int:
	return arena.find_children("*", "SpiritWolf", true, false).size()


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"spirit_of_winter")
	player.traits.add(&"spirit_of_winter")
	await _reset_field()


func _reset_field() -> void:
	await clear_horde()
	for wolf in arena.find_children("*", "SpiritWolf", true, false):
		wolf.free()
	await frames(65)
	place(OPEN_GROUND)
	await frames(6)


func _add_row(count: int = 24) -> Array[Foe]:
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var foes: Array[Foe] = []
	for n in count:
		foes.append(_foe(_spawn_still(OPEN_GROUND + way * (4.0 + n / 6 * 2.0) + way.cross(Vector3.UP) * (n % 6 - 2.5) * 0.7)))
	return foes


func _take(id: StringName, tier: int) -> void:
	TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _press() -> void:
	await frames(3)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()


func _hit(foe: Foe, damage: float) -> void:
	var hit: HitInfo = HitInfo.new()
	hit.damage = damage
	foe.strike(hit, Vector3.ZERO)


func _foe(index: int) -> Foe:
	return Foe.from_swarm(horde, index)


func _find(kind: String) -> Node:
	for node in arena.find_children("*", kind, true, false):
		if not node.is_queued_for_deletion():
			return node
	return null


func _spawn_still(at: Vector3, type: int = 0) -> int:
	horde.spawn(type, at)
	var index: int = horde.get_count() - 1
	horde.agents.speeds[index] = 0.0
	horde.agents.healths[index] = TOUGH
	horde.agents.max_healths[index] = TOUGH
	return index


func _add_knight(at: Vector3) -> BigEnemy:
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	knight.position = at
	arena.add_child(knight)
	knight.get_node("AI").set_physics_process(false)
	return knight


func _until(is_done: Callable, most: int) -> void:
	for n in most:
		if is_done.call():
			return
		await physics_frame
