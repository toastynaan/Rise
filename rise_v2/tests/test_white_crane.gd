extends "res://tests/test_harness.gd"
## Tests the White Crane Fusion (Ki + Frost): the kicks, the three
## transformations, Snow Crane, Falling Crane and the class line.
## Run with: tests/run_all.sh white_crane

const FUSION: StringName = &"white_crane"
const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)

var ice: IceRules


func _run_tests() -> void:
	ice = IceRules.find(self)
	await _test_rule()
	await _test_limits()
	await _test_frozen_road()
	await _test_white_feathers()
	await _test_perch()
	await _test_snow_crane()
	await _test_falling_crane()
	await _test_class_line()


func _rule() -> WhiteCraneRule:
	return WhiteCraneRule.find(self)


func _way() -> Vector3:
	return SkillAim.get_flat_direction(player)


func _jump() -> void:
	player.get_node("Jump").call("request")


func _frozen(at: Vector3, seconds: float = 5.0) -> Foe:
	var foe: Foe = _spawn_still(at)
	horde.agents.thaw_ticks[foe.get_index()] = 0
	ice.freeze(foe.get_index(), seconds)
	return foe


func _land() -> void:
	await _until(func() -> bool: return player.is_on_floor() and not _rule().is_flying(), 240)


func _test_rule() -> void:
	section("Kicks")
	for n in 3:
		await _reset()
		var warm: Foe = _spawn_still(OPEN_GROUND + _way() * 1.0)
		await frames(3)
		_jump()
		await frames(50)
		check("no kick off a warm enemy", _rule().get_kicks() == 0 and _lost(warm) == 0.0)
		await clear_horde()
		await place(OPEN_GROUND)
		var first: Foe = _frozen(OPEN_GROUND + _way() * 0.9)
		var kicks: int = _rule().kick_count
		_jump()
		await _until(func() -> bool: return _rule().kick_count > kicks, 60)
		check("a jump into a Frozen one kicks off it", _rule().kick_count == kicks + 1 and _lost(first) > 0.0)
		check("the crowd cannot push in flight", player.skills.ignores_crowd())
		await _land()
		var flown: float = RiftSpots.flat_distance(player.global_position, OPEN_GROUND)
		check("it flies up to 8 m", flown > 6.0 and flown < 9.0, "%.1f m" % flown)
	await _reset()
	var knight: BigEnemy = _add_knight(OPEN_GROUND + _way() * 1.8)
	await frames(3)
	_jump()
	await frames(50)
	check("no kick off a boss without ice", _rule().get_kicks() == 0)
	await place(OPEN_GROUND)
	ice.freeze_boss(knight, 4.0)
	var before: int = _rule().kick_count
	_jump()
	await _until(func() -> bool: return _rule().kick_count > before, 60)
	check("but off a Brittle one", _rule().kick_count == before + 1 and knight.health.get_ratio() < 1.0)


func _test_limits() -> void:
	section("Six in a row")
	await _reset()
	for n in 9:
		_frozen(OPEN_GROUND + _way() * (0.9 + n * 2.9), 5.0)
	var kicks: int = _rule().kick_count
	_jump()
	await frames(10)
	await _land()
	var chain: int = _rule().kick_count - kicks
	check("they chain, six at most", chain >= 3 and chain <= 6, str(chain))
	await _reset()
	var foe: Foe = _frozen(OPEN_GROUND + _way() * 0.9)
	kicks = _rule().kick_count
	_rule().kick(foe)
	await _land()
	await place(OPEN_GROUND)
	_jump()
	await frames(50)
	check("one freeze, one kick", _rule().kick_count == kicks + 1)
	await _reset()
	for n in 6:
		_rule().kick(_frozen(OPEN_GROUND + _way().rotated(Vector3.UP, 2.0) * 7.0))
	check("after six they are tired", _rule().is_tired())
	await _land()
	await clear_horde()
	await place(OPEN_GROUND)
	_frozen(OPEN_GROUND + _way() * 0.9)
	kicks = _rule().kick_count
	_jump()
	await frames(45)
	check("no kick while they rest", _rule().kick_count == kicks)
	await frames(130)
	check("two seconds on the floor and they can again", not _rule().is_tired() and _rule().get_kicks() == 0)


func _test_frozen_road() -> void:
	section("Frozen Road")
	await _reset()
	for n in 36:
		_spawn_still(OPEN_GROUND + _way() * (2.0 + n / 3 * 1.1) + _way().cross(Vector3.UP) * (n % 3 - 1.0) * 1.0)
	var wave: Ability = await _take(&"ki_wave", 3)
	wave.set_physics_process(false)
	wave.call("_activate")
	await frames(110)
	var frozen: int = ice.count_frozen()
	check("some stand Frozen", frozen >= 3 and frozen <= 10, str(frozen))


func _test_white_feathers() -> void:
	section("White Feathers")
	await _reset()
	var ahead: Array[Foe] = []
	for n in 5:
		ahead.append(_spawn_still(OPEN_GROUND + _way() * 5.0 + _way().cross(Vector3.UP) * (n - 2.0)))
	var shards: Ability = await _take(&"ice_shards", 3)
	shards.set_physics_process(false)
	for n in 3:
		await place(OPEN_GROUND)
		var before: float = ahead.reduce(func(sum: float, foe: Foe) -> float: return sum + _lost(foe), 0.0)
		_rule().kick(_frozen(OPEN_GROUND + _way() * 0.9, 1.0))
		await frames(40)
		var after: float = ahead.reduce(func(sum: float, foe: Foe) -> float: return sum + _lost(foe), 0.0)
		check("a kick throws shards at those ahead", after > before)
		await _land()


func _test_perch() -> void:
	section("The Perch")
	for n in 3:
		await _reset()
		var foe: Foe = _spawn_still(OPEN_GROUND + _way() * 1.1)
		var prison: Ability = await _take(&"ice_prison", 3)
		prison.set_physics_process(false)
		prison.call("_activate")
		await frames(20)
		check("a pillar stands", Perch.find(self) != null)
		var kicks: int = _rule().kick_count
		_rule().get("_targets").kicked[foe.get_key()] = true
		_jump()
		await _until(func() -> bool: return _rule().is_perched(), 60)
		await frames(20)
		check("a jump lands on top", _rule().is_perched() and player.global_position.y > 1.9, "%.1f m" % player.global_position.y)
		await frames(75)
		check("the player stands there", _rule().is_perched())
		await _until(func() -> bool: return not _rule().is_perched(), 60)
		check("then it cracks, and the leap is no kick", Perch.find(self) == null and _rule().kick_count == kicks and _rule().is_flying())
		await _land()


func _test_snow_crane() -> void:
	section("Snow Crane")
	for round_number in 3:
		await _reset()
		for n in 90:
			_spawn_still(OPEN_GROUND + _way() * (1.5 + n / 6 * 1.05) + _way().cross(Vector3.UP) * (n % 6 - 2.5) * 1.1)
		var crane: Ability = await _take(&"snow_crane", 0)
		crane.set_physics_process(false)
		check("it flies", bool(crane.call("_activate")))
		await frames(75)
		check("up to fourteen freeze", ice.count_frozen() >= 10 and ice.count_frozen() <= 14, str(ice.count_frozen()))


func _test_falling_crane() -> void:
	section("Falling Crane")
	for n in 3:
		await _reset()
		TrainingBuild.set_class(player, &"frostfist", 0)
		await _press()
		await frames(28)
		check("the player rises", player.global_position.y > 2.5, "%.1f m" % player.global_position.y)
		var goal: Vector3 = SkillAim.get_ground_point(player, 12.0)
		var iced: Foe = _frozen(goal + Vector3(1.8, 0.0, 0.0))
		var warm: Foe = _spawn_still(goal + Vector3(-1.8, 0.0, 0.0))
		await _until(func() -> bool: return not player.skills.is_skill_moving(), 120)
		check("and lands where they look", RiftSpots.flat_distance(player.global_position, goal) < 2.0)
		check("the Frozen one takes the blow, the other freezes", _lost(iced) > 0.0 and ice.is_frozen(warm.get_index()))
	await _reset()
	TrainingBuild.set_class(player, &"frostfist", 0)
	for n in 6:
		_rule().kick(_frozen(OPEN_GROUND + _way().rotated(Vector3.UP, 2.0) * 7.0))
	await _press()
	await _until(func() -> bool: return player.skills.is_skill_moving(), 10)
	await _until(func() -> bool: return not player.skills.is_skill_moving(), 120)
	check("the count starts again", _rule().get_kicks() == 0 and not _rule().is_tired())


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"frostfist", 5)
	await _press()
	await frames(28)
	var goal: Vector3 = SkillAim.get_ground_point(player, 12.0)
	_frozen(goal + _way() * 0.8)
	var ahead: Array[Foe] = []
	for out: float in [3.5, 6.5, 9.5]:
		ahead.append(_spawn_still(goal + _way() * out))
	var kicks: int = _rule().kick_count
	await _until(func() -> bool: return _rule().kick_count > kicks, 120)
	check("Never Down: the dive kicks on", _rule().kick_count > kicks)
	check("The Road Makes Itself", ahead.filter(func(foe: Foe) -> bool: return ice.is_frozen(foe.get_index())).size() >= 2)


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
