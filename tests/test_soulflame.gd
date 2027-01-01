extends "res://tests/test_harness.gd"
## Tests the Soulflame Fusion (Fire + Soul): the wisps, their limit and how
## often they fly, the three transformations, Will-o'-Wisp, Vigil and the
## class line.
## Run with: tests/run_all.sh soulflame

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const BRUTE: int = 1

var burn: BurnRules
var wisps: BlueWisps


func _run_tests() -> void:
	burn = BurnRules.find(self)
	await _test_rule()
	await _test_torchbearers()
	await _test_drawn_flame()
	await _test_blue_hearth()
	await _test_will_o_wisp()
	await _test_vigil()
	await _test_class_line()


func _test_rule() -> void:
	section("The burning dead leave wisps")
	await _reset()
	for n in 15:
		var index: int = _spawn_still(OPEN_GROUND + Vector3(n - 7.0, 0.0, -6.0))
		if n > 0:
			burn.ignite(index, 9.0, 0.1)
		_hit(_foe(index), TOUGH * 2.0)
	await frames(5)
	check("fourteen die Burning and twelve wisps follow", wisps.count() == 12, str(wisps.count()))
	await frames(120)
	check("they stay close behind", wisps.following.all(func(wisp: BlueWisps.Wisp) -> bool: return RiftSpots.flat_distance(wisp.place, player.global_position) < 7.5))
	check("they do not fly by themselves", wisps.hunting.is_empty())
	var foes: Array[Foe] = _add_row(8)
	_take(&"soul_shards", 0)
	var rule: SoulflameRule = SoulflameRule.find(self)
	await _until(func() -> bool: return rule.sent_count == 1, 200)
	check("a Soul ability sends them all", wisps.count() == 0 and rule.sent_count == 1)
	await _until(func() -> bool: return wisps.hunting.is_empty(), 300)
	var burning: int = foes.filter(func(foe: Foe) -> bool: return foe.get_index() != -1 and burn.is_burning(foe.get_index())).size()
	check("they set the crowd on fire", burning >= 6, "%d of 8" % burning)
	wisps.born(OPEN_GROUND)
	await frames(60)
	check("they do not fly again so soon", rule.sent_count == 1 and wisps.count() == 1)
	await _until(func() -> bool: return rule.sent_count == 2, 400)
	check("but after six seconds", rule.sent_count == 2)
	var knight: BigEnemy = _add_knight(OPEN_GROUND + Vector3(0.0, 0.0, -8.0))
	await clear_horde()
	remove_abilities()
	wisps.hunt_from(OPEN_GROUND)
	await _until(func() -> bool: return knight.health.get_ratio() < 1.0, 300)
	check("one reaches a boss", knight.health.get_ratio() < 1.0)
	knight.free()


func _test_torchbearers() -> void:
	section("Torchbearers")
	for round_number in 3:
		await _reset()
		var burning: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -5.0)))
		burn.ignite(burning.get_index(), 60.0, 0.1)
		_take(&"soul_shards", 3)
		await frames(20)
		var fresh: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(3.5, 0.0, -8.0)))
		var is_carried: Array[bool] = [false]
		await _until(func() -> bool:
			for shard in arena.find_children("*", "TorchShard", true, false):
				is_carried[0] = is_carried[0] or (shard as TorchShard)._is_lit
			return burn.is_burning(fresh.get_index()), 400)
		remove_abilities()
		check("a shard carries fire to one that does not burn", is_carried[0] and burn.is_burning(fresh.get_index()))


func _test_drawn_flame() -> void:
	section("Drawn Flame")
	await _reset()
	var burning: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -6.0)))
	var between: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.3, 0.0, -3.0)))
	burn.ignite(burning.get_index(), 9.0, 50.0)
	_take(&"soul_drain", 3)
	await _until(func() -> bool: return not burn.is_burning(burning.get_index()), 200)
	check("the fire is pulled out", not burn.is_burning(burning.get_index()))
	check("the rest of it hurts at once", TOUGH * (1.0 - burning.get_health_share()) > 180.0, "%.0f" % (TOUGH * (1.0 - burning.get_health_share())))
	check("it lights who stands between", burn.is_burning(between.get_index()))
	remove_abilities()


func _test_blue_hearth() -> void:
	section("Blue Hearth")
	await _reset()
	var place_of_fire: Vector3 = OPEN_GROUND + Vector3(0.0, 0.0, -7.0)
	for n in 20:
		_spawn_still(place_of_fire + Vector3(n % 5 * 0.6 - 1.2, 0.0, n / 5 * 0.6 - 1.0))
	_take(&"burning_ground", 3)
	await _until(func() -> bool: return _find("BlueHearth") != null, 400)
	remove_abilities()
	await frames(40)
	var hearth: BlueHearth = _find("BlueHearth")
	for index in range(horde.get_count() - 1, -1, -1):
		if hearth.patch.covers(horde.agents.positions[index]):
			burn.ignite(index, 5.0, 1.0)
			_hit(_foe(index), TOUGH * 2.0)
	await frames(5)
	check("wisps born in the fire wait there, more than twelve", wisps.waiting.size() > 12 and wisps.waiting.size() <= 18, str(wisps.waiting.size()))
	await clear_horde()
	_spawn_still(place_of_fire + Vector3(0.0, 0.0, -6.0))
	await frames(5)
	place(hearth.patch.position)
	await _until(func() -> bool: return wisps.waiting.is_empty(), 60)
	check("they all rise when the player runs through", wisps.waiting.is_empty() and wisps.hunting.size() > 12, str(wisps.hunting.size()))


func _test_will_o_wisp() -> void:
	section("Will-o'-Wisp")
	await _reset()
	var near: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -6.0)))
	var inside: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -2.5)))
	_take(&"will_o_wisp", 0)
	var great: Ability = player.loadout.get_abilities()[0]
	await _until(func() -> bool: return burn.is_burning(near.get_index()), 300)
	check("it burns what stands on its way", burn.is_burning(near.get_index()) and not burn.is_burning(inside.get_index()))
	await frames(60)
	var gap: float = RiftSpots.flat_distance(great.get_place(), player.global_position)
	check("it circles 6 m from the player", absf(gap - 6.0) < 1.2, "%.1f m" % gap)
	var reach: float = great.get_reach()
	for n in 3:
		wisps.wait_at(OPEN_GROUND + Vector3(6.0, 0.0, 0.0))
	await _until(func() -> bool: return great.eaten == 3, 300)
	check("it eats small wisps and grows", great.eaten == 3 and great.get_reach() > reach, "%.2f to %.2f" % [reach, great.get_reach()])
	for n in 9:
		wisps.wait_at(OPEN_GROUND + Vector3(6.0, 0.0, 0.0))
	await _until(func() -> bool: return great.eaten == 0, 400)
	check("after twelve it breaks into twelve", great.eaten == 0 and wisps.hunting.size() >= 10, str(wisps.hunting.size()))
	remove_abilities()


func _test_vigil() -> void:
	section("Vigil")
	await _reset()
	TrainingBuild.set_class(player, &"soulflame_adept", 1)
	var reaches: Array[float] = []
	for count: int in [0, 4, 12]:
		await _reset_field()
		wisps.clear()
		for n in count:
			wisps.born(OPEN_GROUND)
		await _press()
		await frames(3)
		var circle: VigilCircle = _find("VigilCircle")
		reaches.append(circle.radius)
		check("%d wisps: they are the candles" % count, circle.candles == maxi(count, 3) and wisps.count() == 0)
		var inside: Foe = _foe(_spawn_still(circle.global_position + Vector3(1.0, 0.0, 0.0)))
		var weak: int = _spawn_still(circle.global_position + Vector3(0.0, 0.0, 1.2))
		horde.agents.healths[weak] = 1.0
		var weak_serial: int = horde.agents.serials[weak]
		await _until(func() -> bool: return _find("VigilCircle") == null, 300)
		check("%d wisps: the ring burns those inside" % count, inside.get_health_share() < 1.0 and burn.is_burning(inside.get_index()))
		check("%d wisps: the dead leave a wisp" % count, wisps.count() == 1, "%d, %s" % [wisps.count(), horde.agents.find(weak_serial)])
	check("more wisps make it wider", reaches[0] < reaches[1] and reaches[1] < reaches[2], str(reaches))


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"soulflame_adept", 5)
	for n in 6:
		wisps.born(OPEN_GROUND)
	await _press()
	await frames(3)
	var center: Vector3 = (_find("VigilCircle") as VigilCircle).global_position
	var fading: Foe = _foe(_spawn_still(center + Vector3(9.0, 0.0, 0.0)))
	horde.agents.healths[fading.get_index()] = TOUGH * 0.2
	horde.status.marks.mark(fading.get_index(), 20.0)
	burn.ignite(fading.get_index(), 20.0, 0.1)
	var beside: Foe = _foe(_spawn_still(center + Vector3(10.0, 0.0, 0.0)))
	await _until(func() -> bool: return _find("VigilCircle") == null, 300)
	check("Epic: the candles hunt", wisps.hunting.size() >= 5, str(wisps.hunting.size()))
	check("Mythic: Last Light follows", _find("LastLight") != null)
	wisps.hunting.clear()
	await _until(func() -> bool: return _find("LastLight") == null, 200)
	check("it takes a Burning Fading one and hurts the one beside", not fading.is_alive() and beside.get_health_share() < 1.0)
	TrainingBuild.clear_class(player)


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"soulflame")
	player.traits.add(&"soulflame")
	wisps = BlueWisps.of(arena)
	await _reset_field()
	wisps.clear()


func _reset_field() -> void:
	await clear_horde()
	for patch in FirePatches.find(arena).all:
		patch.die_down()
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
