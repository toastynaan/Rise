extends "res://tests/test_harness.gd"
## Tests the Absolute Storm Fusion (Frost + Lightning): the ice that moves
## with the arcs and its limit, the three transformations, Frozen Sky, White
## Thread and the class line.
## Run with: tests/run_all.sh absolute_storm

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const BRUTE: int = 1

var ice: IceRules
var shock: ShockRules


func _run_tests() -> void:
	ice = IceRules.find(self)
	shock = ShockRules.find(self)
	await _test_rule()
	await _test_limit()
	await _test_storm_fence()
	await _test_pinball()
	await _test_frozen_bolt()
	await _test_frozen_sky()
	await _test_white_thread()
	await _test_class_line()


func _test_rule() -> void:
	section("The ice moves")
	await _reset()
	check("the Fusion turns the rule on", AbsoluteStormRule.of(self) != null)
	var line: Array[Foe] = []
	for n in 3:
		line.append(_foe(_spawn_still(Vector3(n * 3.0, 0.0, -6.0))))
	ice.freeze(line[0].get_index(), 5.0)
	shock.shock(line[0].get_index(), 5.0, 1.0)
	_hit(line[0])
	await frames(3)
	check("an arc from a statue freezes the next one", ice.is_frozen(line[1].get_index()) and shock.is_foe_shocked(line[1]))
	check("and goes no further by itself", not ice.is_frozen(line[2].get_index()))
	_hit(line[1])
	await frames(3)
	check("the next hit moves it on, past the old statue", ice.is_frozen(line[2].get_index()))
	await _reset()
	var warm: Foe = _foe(_spawn_still(Vector3(0.0, 0.0, -6.0)))
	var other: Foe = _foe(_spawn_still(Vector3(3.0, 0.0, -6.0)))
	shock.shock(warm.get_index(), 5.0, 1.0)
	_hit(warm)
	await frames(3)
	check("an arc from a warm enemy freezes nobody", not ice.is_frozen(other.get_index()))
	ice.freeze(warm.get_index(), 5.0)
	shock.shock(warm.get_index(), 5.0, 1.0)
	var brute: Foe = _foe(_spawn_still(Vector3(0.0, 0.0, -7.5), BRUTE))
	_hit(warm)
	await frames(3)
	check("a heavy enemy turns Brittle", ice.is_brittle(brute.get_index()))
	await _reset()
	var statue: Foe = _foe(_spawn_still(Vector3(0.0, 0.0, -6.0)))
	var knight: BigEnemy = _add_knight(Vector3(0.0, 0.0, -8.5))
	ice.freeze(statue.get_index(), 5.0)
	shock.shock(statue.get_index(), 5.0, 1.0)
	_hit(statue)
	await frames(3)
	check("a boss too", ice.get_boss_ice(knight) != null)
	knight.free()


func _test_limit() -> void:
	section("Its limit")
	await _reset()
	var statues: Array[Foe] = []
	for n in 12:
		statues.append(_foe(_spawn_still(Vector3(n * 1.6 - 9.0, 0.0, -6.0))))
		_spawn_still(Vector3(n * 1.6 - 9.0, 0.0, -8.0))
	for statue in statues:
		ice.freeze(statue.get_index(), 5.0)
		shock.shock(statue.get_index(), 5.0, 1.0)
	for statue in statues:
		_hit(statue)
	await frames(20)
	check("at most five a second", AbsoluteStormRule.of(self).iced_count == 5 and ice.count_frozen() == 17, "%d" % ice.count_frozen())


func _test_storm_fence() -> void:
	section("Storm Fence")
	await _reset()
	for n in 14:
		_spawn_still(OPEN_GROUND + Vector3(n % 2 * 0.8 - 0.4, 0.0, -4.0 - n * 0.4))
	_take(&"glacier_breaker", 3)
	await _until(func() -> bool: return _find("StormFence") != null, 200)
	silence_abilities()
	check("lightning runs along the row", _find("StormFence") != null)
	var runner: Foe = _foe(_spawn_still(OPEN_GROUND + (_first_way() * 2.0)))
	await _until(func() -> bool: return shock.is_foe_shocked(runner), 90)
	check("it strikes who stands between the spikes", shock.is_foe_shocked(runner))
	await _until(func() -> bool: return AbsoluteStormRule.of(self).iced_count > 0 or _count_numb() > 1, 90)
	check("and sets the Frozen off", AbsoluteStormRule.of(self).iced_count > 0 or _count_numb() > 1)
	await frames(200)
	check("it ends with the spikes", _find("StormFence") == null)


func _test_pinball() -> void:
	section("Pinball")
	await _reset()
	TrainingBuild.set_ability(player, &"ball_lightning", 3, 1, 0, true)
	_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -9.0))
	await _until(func() -> bool: return not LightningBall.get_all(self).is_empty(), 200)
	silence_abilities()
	await clear_horde()
	var ball: LightningBall = LightningBall.get_all(self)[0]
	ball.time_left = 15.0
	ball.global_position = Vector3(0.0, 0.0, 0.0)
	var statues: Array[Foe] = []
	for n in 6:
		var foe: Foe = _foe(_spawn_still(Vector3(cos(n * TAU / 6.0), 0.0, sin(n * TAU / 6.0)) * 4.0))
		ice.freeze(foe.get_index(), 5.0)
		statues.append(foe)
	ball.interval = 100.0
	ball._strike_wait = 100.0
	ball.push(Vector3.RIGHT)
	await frames(100)
	var struck: int = 0
	for foe in statues:
		struck += int(foe.get_health_share() < 1.0)
	check("a ball bounces from statue to statue", struck >= 4, "%d of 6 struck" % struck)
	check("and stays among them", ball.global_position.length() < 6.0)
	ball.queue_free()


func _test_frozen_bolt() -> void:
	section("Frozen Bolt")
	await _reset()
	var foes: Array[Foe] = []
	for n in 8:
		foes.append(_foe(_spawn_still(OPEN_GROUND + Vector3(n * 1.5 - 5.0, 0.0, -6.0))))
	_take(&"lightning_bolt", 3)
	raise(&"lightning_bolt", "cooldown", 0)
	await _until(func() -> bool: return IceTrees.count(self) > 0, 200)
	check("a bolt stands as a tree", IceTrees.count(self) > 0 and IceTrees.count(self) <= IceTrees.MOST)
	await frames(100)
	silence_abilities()
	var struck: int = 0
	for foe in foes:
		struck += int(foe.get_health_share() < 1.0)
	check("the next one goes out through its branches", struck >= 6, "%d of 8 struck" % struck)
	for n in 9:
		IceTrees.grow(self, Vector3(n - 4.0, 0.0, -9.0), 1.0)
	check("at most four trees", IceTrees.count(self) == IceTrees.MOST)
	await frames(70)
	check("they melt", IceTrees.count(self) == 0)


func _test_frozen_sky() -> void:
	section("Frozen Sky")
	await _reset()
	var statues: Array[Foe] = []
	for n in 13:
		var foe: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(n * 1.2 - 7.0, 0.0, -6.0)))
		statues.append(foe)
		ice.freeze(foe.get_index(), 5.0)
	for n in 6:
		_spawn_still(OPEN_GROUND + Vector3(n * 2.0 - 5.0, 0.0, -7.6))
	await frames(3)
	_take(&"frozen_sky", 0)
	await _until(func() -> bool: return _find("LiftedStatues") != null, 200)
	remove_abilities()
	await frames(32)
	var lifted: int = 0
	for foe in statues:
		lifted += int(foe.get_position().y > 1.5)
	check("ten statues go up", lifted == 10, "%d" % lifted)
	await _until(func() -> bool: return _find("LiftedStatues") == null, 200)
	await frames(90)
	var hurt: int = 0
	for foe in statues:
		hurt += int(foe.get_health_share() < 1.0 and foe.get_position().y < 0.5)
	check("struck, and down again", hurt >= 10, "%d" % hurt)
	await _reset()
	for n in 5:
		_spawn_still(OPEN_GROUND + Vector3(n * 1.2, 0.0, -6.0))
	_take(&"frozen_sky", 0)
	await _until(func() -> bool: return _find("LiftedStatues") != null, 200)
	check("with nobody Frozen it freezes three", _find("LiftedStatues") != null and (_find("LiftedStatues") as LiftedStatues).serials.size() == 3)
	remove_abilities()
	await _until(func() -> bool: return _find("LiftedStatues") == null, 200)


func _test_white_thread() -> void:
	section("White Thread")
	await _reset()
	TrainingBuild.set_class(player, &"rimestorm_mage", 1)
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var side: Vector3 = way.cross(Vector3.UP)
	var ahead: Array[Foe] = []
	for n in 6:
		ahead.append(_foe(_spawn_still(OPEN_GROUND + way * (2.0 + n * 2.0))))
	var behind: Foe = _foe(_spawn_still(OPEN_GROUND - way * 2.5))
	await _press()
	await frames(100)
	var iced: int = 0
	for foe in ahead:
		iced += int(ice.is_frozen(foe.get_index()) and shock.is_foe_shocked(foe))
	check("it freezes and shocks those ahead, one by one", iced == 6, "%d of 6" % iced)
	check("and nobody behind", not ice.is_frozen(behind.get_index()))
	var aside: Foe = _foe(_spawn_still(OPEN_GROUND + way * 12.0 + side * 3.0))
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(atan2(-side.x, -side.z), -0.4)
	await frames(30)
	check("turning the camera turns it", ice.is_frozen(aside.get_index()))
	await _until(func() -> bool: return _find("ThreadRun") == null, 300)
	check("it ends", _find("ThreadRun") == null)


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(0.0, -0.4)
	TrainingBuild.set_class(player, &"rimestorm_mage", 3)
	await frames(3)
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var line: Array[Foe] = []
	for n in 5:
		line.append(_foe(_spawn_still(OPEN_GROUND + way * (2.0 + n * 2.0))))
	await _press()
	await frames(70)
	(_find("ThreadRun") as ThreadRun).time_left = 0.0
	var before: float = line[0].get_health_share()
	await _until(func() -> bool: return _find("ThreadRun") == null, 120)
	check("Epic: it runs back and strikes them again", line[0].get_health_share() < before)
	await _reset()
	TrainingBuild.set_class(player, &"rimestorm_mage", 5)
	for n in 5:
		_spawn_still(OPEN_GROUND + way * (2.0 + n * 2.0))
	var statue: Foe = _foe(_spawn_still(OPEN_GROUND - way * 6.0))
	ice.freeze(statue.get_index(), 5.0)
	await _press()
	await frames(20)
	check("Mythic: every Frozen enemy is Shocked", AbsoluteStormRule.of(self).is_storming() and shock.is_foe_shocked(statue))
	TrainingBuild.clear_class(player)


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"absolute_storm")
	await clear_horde()
	await frames(65)
	place(OPEN_GROUND)
	await frames(6)
	AbsoluteStormRule.of(self).iced_count = 0


func _take(id: StringName, tier: int) -> void:
	TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _press() -> void:
	await frames(3)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()


func _hit(foe: Foe) -> void:
	var hit: HitInfo = HitInfo.new()
	hit.damage = 1.0
	foe.strike(hit, Vector3.ZERO)


## The way the first row of a Storm Fence runs.
func _first_way() -> Vector3:
	var fence: StormFence = _find("StormFence")
	return Vector3.FORWARD if fence == null else (fence._to - fence._from).normalized()


func _count_numb() -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(shock.is_numb(index))
	return count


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
