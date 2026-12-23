extends "res://tests/test_harness.gd"
## Tests the Dragon Fist Fusion (Fire + Ki): the cone, its three
## transformations, Dragon's Breath, Dragon Rush and the class line.
## Run with: tests/run_all.sh dragon_fist

const FUSION: StringName = &"dragon_fist"
const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const AHEAD: Vector3 = Vector3(0.0, 0.0, -1.0)

var burn: BurnRules


func _run_tests() -> void:
	burn = BurnRules.find(self)
	await _test_rule()
	await _test_bellows()
	await _test_sleeping_sun()
	await _test_coiled_dragon()
	await _test_dragons_breath()
	await _test_dragon_rush()
	await _test_class_line()


func _rule() -> DragonFistRule:
	return DragonFistRule.find(self)


func _light(foe: Foe, seconds: float) -> void:
	burn.ignite(foe.get_index(), 30.0, 0.1)
	horde.agents.burn_ages[foe.get_index()] = seconds


func _test_rule() -> void:
	section("Fire leaves through the back")
	await _reset()
	var struck: Foe = _spawn_still(OPEN_GROUND + AHEAD * 2.0)
	var behind: Foe = _spawn_still(OPEN_GROUND + AHEAD * 5.0)
	var far: Foe = _spawn_still(OPEN_GROUND + AHEAD * 11.0)
	var beside: Foe = _spawn_still(OPEN_GROUND + AHEAD * 3.0 + Vector3(3.0, 0.0, 0.0))
	await _blow([struck], AHEAD)
	await frames(10)
	check("no cone without fire", _rule().cone_count == 0)
	_light(struck, 0.3)
	_blow([struck], AHEAD)
	await frames(30)
	check("a short fire reaches the next behind", _rule().cone_count == 1 and burn.is_burning(behind.get_index()) and _lost(behind) > 0.0, "%.1f m" % _rule().last_length)
	check("not the far one, nor one beside", _lost(far) == 0.0 and _lost(beside) == 0.0)
	check("the struck one burns no more", not burn.is_burning(struck.get_index()))
	burn.put_out(behind.get_index())
	_light(struck, 9.0)
	_blow([struck], AHEAD)
	await frames(40)
	check("a long fire reaches 12 m", _rule().last_length >= 12.0 and burn.is_burning(far.get_index()), "%.1f m" % _rule().last_length)
	await clear_horde()
	var knight: BigEnemy = _add_knight(OPEN_GROUND + AHEAD * 3.0)
	var last: Foe = _spawn_still(OPEN_GROUND + AHEAD * 7.0)
	knight.status.put(Status.Kind.BURNING, 9.0, 1.0)
	await frames(130)
	_blow([Foe.from_boss(knight)], AHEAD)
	await frames(30)
	check("a boss gives its fire too", _lost(last) > 0.0 and not knight.status.has(Status.Kind.BURNING), "%.1f m" % _rule().last_length)
	check("two seconds count for it", _rule().last_length > 6.0)


func _test_bellows() -> void:
	section("Bellows")
	await _reset()
	var foe: Foe = _spawn_still(OPEN_GROUND + AHEAD * 1.5)
	var flurry: Ability = await _take(&"flurry", 3)
	check("Flurry has it", flurry.is_on("bellows"))
	flurry.set_physics_process(false)
	_light(foe, 0.1)
	for n in 2:
		flurry.call("_activate")
		await frames(4)
	check("two light punches count as two seconds", _rule().get_burned(foe) > 2.0, "%.1f s" % _rule().get_burned(foe))
	flurry.call("_activate")
	await frames(5)
	check("the third throws a longer cone", _rule().last_length > 6.5, "%.1f m" % _rule().last_length)
	check("and the count is gone", _rule().get_burned(foe) == 0.0)


func _test_sleeping_sun() -> void:
	section("Sleeping Sun")
	for n in 3:
		await _reset()
		var foe: Foe = _spawn_still(OPEN_GROUND + AHEAD * 2.0)
		var beyond: Foe = _spawn_still(OPEN_GROUND + AHEAD * 2.0 + Vector3(4.0, 0.0, 0.0))
		var palm: Ability = await _take(&"palm_strike", 3)
		palm.set_physics_process(false)
		_light(foe, 2.0)
		var cones: int = _rule().cone_count
		palm.call("_activate")
		await frames(8)
		check("the fire is sealed in", _rule().get_sealed_count() == 1 and _rule().cone_count == cones and not burn.is_burning(foe.get_index()))
		# To the other side of it, so that the cone goes along +X.
		await place(foe.get_position() + Vector3(-2.0, 0.0, 0.0))
		await _until(func() -> bool: return _rule().cone_count > cones, 180)
		await frames(20)
		check("it leaves away from the player", _lost(beyond) > 0.0)


func _test_coiled_dragon() -> void:
	section("Coiled Dragon")
	await _reset()
	var close: Foe = _spawn_still(OPEN_GROUND + Vector3(1.9, 0.0, 0.0))
	var far: Foe = _spawn_still(OPEN_GROUND + AHEAD * 11.0)
	var nova: Ability = await _take(&"flame_nova", 3)
	nova.set_physics_process(false)
	for n in 3:
		nova.call("_activate")
		await frames(30)
		var before: float = _lost(close)
		await frames(60)
		check("it coils and burns who stands in it", CoiledDragon.find(self) != null and _lost(close) > before)
		var lost: float = _lost(far)
		_blow([close], AHEAD)
		await frames(60)
		check("a heavy blow sends it out", CoiledDragon.find(self) == null and _lost(far) > lost)


func _test_dragons_breath() -> void:
	section("Dragon's Breath")
	await _reset()
	var foes: Array[Foe] = []
	for n in 14:
		foes.append(_spawn_still(OPEN_GROUND + Vector3(0.9 * (n % 2), 0.0, -3.0 - n * 1.2)))
	var breath: Ability = await _take(&"dragons_breath", 0)
	await frames(3)
	breath.set_physics_process(false)
	for round_number in 3:
		breath.set("punches", 0)
		for foe in foes:
			burn.put_out(foe.get_index())
		var before: float = _lost(foes[0])
		for n in 10:
			_blow([foes[0], foes[1]], AHEAD)
			await frames(1)
		check("a blow on two is one punch", int(breath.get("punches")) == 10, str(breath.get("punches")))
		breath.set_physics_process(true)
		await frames(40)
		check("with nobody Burning it waits", _find("FlyingDragon") == null)
		_light(foes[2], 1.0)
		_light(foes[7], 1.0)
		await _until(func() -> bool: return _find("FlyingDragon") != null, 60)
		check("then it flies", _find("FlyingDragon") != null and before >= 0.0)
		await _until(func() -> bool: return _find("FlyingDragon") == null, 600)
		var lit: int = foes.filter(func(foe: Foe) -> bool: return burn.is_burning(foe.get_index())).size()
		check("it burns those along the way", lit >= 7, "%d of 14" % lit)


func _test_dragon_rush() -> void:
	section("Dragon Rush")
	for n in 3:
		await _reset()
		TrainingBuild.set_class(player, &"fist_of_the_sun", 0)
		var way: Vector3 = SkillAim.get_flat_direction(player)
		var first: Foe = _spawn_still(OPEN_GROUND + way * 2.5)
		var crowd: Array[Foe] = []
		for m in 6:
			crowd.append(_spawn_still(OPEN_GROUND + way * (4.0 + m) + way.cross(Vector3.UP) * 0.8))
		var cones: int = _rule().cone_count
		await _press()
		await frames(3)
		health.invulnerable = false
		health.take_damage(20.0)
		health.invulnerable = true
		check("nothing hurts the player on the way", health.get_ratio() >= 1.0)
		await _until(func() -> bool: return not player.skills.ignores_crowd(), 120)
		await frames(20)
		var ran: float = RiftSpots.flat_distance(player.global_position, OPEN_GROUND)
		check("it runs 12 m", absf(ran - 12.0) < 1.5, "%.1f m" % ran)
		check("the first enemy came along", RiftSpots.flat_distance(first.get_position(), OPEN_GROUND) > 10.0)
		check("the crowd burns", crowd.all(func(foe: Foe) -> bool: return _lost(foe) > 0.0))
		check("the last punch throws a full cone", _rule().cone_count > cones and _rule().last_length >= 12.0, "%d cones, %.1f m" % [_rule().cone_count - cones, _rule().last_length])
	await _reset()
	TrainingBuild.set_class(player, &"fist_of_the_sun", 0)
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var knight: BigEnemy = _add_knight(OPEN_GROUND + ahead * 6.0)
	await _press()
	await _until(func() -> bool: return not player.skills.ignores_crowd(), 120)
	await frames(5)
	check("it stops at a boss, which takes the blow", knight.health.get_ratio() < 1.0 and RiftSpots.flat_distance(player.global_position, OPEN_GROUND) < 6.0)
	check("with a full cone", _rule().last_length >= 12.0)


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"fist_of_the_sun", 5)
	var way: Vector3 = SkillAim.get_flat_direction(player)
	_spawn_still(OPEN_GROUND + way * 2.5)
	var burning: Array[Foe] = []
	for n in 6:
		var foe: Foe = _spawn_still(OPEN_GROUND + way * 17.0 + way.cross(Vector3.UP) * (n - 2.5) * 1.6)
		_light(foe, 3.0)
		burning.append(foe)
	var cones: int = _rule().cone_count
	await _press()
	await _until(func() -> bool: return not player.skills.ignores_crowd(), 180)
	await frames(10)
	var ran: float = RiftSpots.flat_distance(player.global_position, OPEN_GROUND)
	check("The Dragon Turns: it goes on after 12 m", ran > 16.0, "%.1f m" % ran)
	check("One Breath: all their fires leave", _rule().cone_count - cones >= 5, str(_rule().cone_count - cones))


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	await clear_horde()
	for enemy in Hits.get_big_enemies(player):
		enemy.free()
	await frames(30)
	health.heal(9999.0)
	TrainingBuild.unlock_fusion(player, FUSION)
	await place(OPEN_GROUND)
	await frames(6)


## Waits until the swarm knows whoever was just added.
func _take(id: StringName, tier: int) -> Ability:
	await frames(3)
	return TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _press() -> void:
	await frames(3)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()


func _foe(index: int) -> Foe:
	return Foe.from_swarm(horde, index)


func _lost(foe: Foe) -> float:
	return TOUGH * (1.0 - foe.get_health_share())


func _find(kind: String) -> Node:
	for node in arena.find_children("*", kind, true, false):
		if not node.is_queued_for_deletion():
			return node
	return null


func _spawn_still(at: Vector3, type: int = 0) -> Foe:
	horde.spawn(type, at)
	var index: int = horde.get_count() - 1
	horde.agents.speeds[index] = 0.0
	horde.agents.healths[index] = TOUGH
	horde.agents.max_healths[index] = TOUGH
	return _foe(index)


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


## A heavy blow of the player's own, straight ahead.
func _blow(foes: Array[Foe], way: Vector3) -> void:
	var ki: KiRules = KiRules.find(self)
	var hit: HitInfo = ki.make_hit(&"test", 1.0)
	ki.open_blow(hit, player.global_position, way)
	for foe in foes:
		foe.strike(hit, way)
