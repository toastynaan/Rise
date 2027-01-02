extends "res://tests/test_harness.gd"
## Tests the Red Ice Fusion (Blood + Frost): spikes of frozen blood and
## their limits, the three transformations, Crimson Glacier, Impaler's Row
## and the class line.
## Run with: tests/run_all.sh red_ice

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const BRUTE: int = 1

var ice: IceRules
var spikes: RedSpikes


func _run_tests() -> void:
	ice = IceRules.find(self)
	await _test_drips()
	await _test_spikes()
	await _test_red_rime()
	await _test_red_icicle()
	await _test_red_snow()
	await _test_crimson_glacier()
	await _test_impalers_row()
	await _test_class_line()


func _test_drips() -> void:
	section("Frozen drips")
	await _reset()
	check("the Fusion turns the rule on", spikes != null)
	var warm: int = _spawn_still(Vector3(6.0, 0.0, -4.0))
	horde.wounds.open(warm, 3, 1.0)
	await frames(240)
	check("the blood of a warm enemy does not freeze", spikes.all.is_empty())
	var cold: int = _spawn_still(Vector3(0.0, 0.0, -4.0))
	horde.wounds.open(cold, 3, 1.0)
	ice.chill(cold, 9.0, 0.3)
	await _until(func() -> bool: return not spikes.all.is_empty(), 400)
	check("that of a Chilled one does", spikes.all.size() == 1 and spikes.all[0].place.distance_to(Vector3(0.0, 0.0, -4.0)) < 0.5)
	await frames(30)
	check("its own spikes do not hurt it", horde.wounds.get_count(cold) == 3)
	var knight: BigEnemy = _add_knight(Vector3(0.0, 0.0, -9.0))
	horde.wounds.open_boss(knight, 3, 1.0)
	ice.chill_boss(knight, 9.0, 0.3)
	await frames(30)
	check("a Chilled boss drips spikes too", spikes.find_near(knight.global_position, 1.0).size() == 1)
	knight.free()


func _test_spikes() -> void:
	section("Spikes")
	await _reset()
	spikes.grow(Vector3(0.0, 0.0, -4.0))
	var body: int = _spawn_still(Vector3(0.0, 0.0, -4.0))
	await frames(10)
	check("whoever walks over them is wounded", horde.wounds.get_count(body) == 1 and horde.get_agent_health(body) < TOUGH)
	await frames(120)
	check("once a second", horde.wounds.get_count(body) == 3, "%d wounds after 2 s" % horde.wounds.get_count(body))
	var knight: BigEnemy = _add_knight(Vector3(0.0, 0.0, -4.0))
	await frames(10)
	check("a boss too", horde.wounds.get_boss_count(knight) == 1)
	knight.free()
	await frames(260)
	check("they last six seconds", spikes.all.is_empty())
	spikes.grow(player.global_position)
	var health: float = player.health.get_current_health()
	await frames(40)
	check("and never hurt the player", player.health.get_current_health() == health)
	for n in 90:
		spikes.grow(Vector3((n % 10) - 5.0, 0.0, -9.0 + floorf(n / 10.0)))
	check("at most 60 patches", spikes.all.size() == RedSpikes.CAPACITY)


func _test_red_rime() -> void:
	section("Red Rime")
	await _reset()
	var body: int = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -2.0))
	horde.wounds.open(body, 2, 1.0)
	var clean: int = _spawn_still(OPEN_GROUND + Vector3(2.0, 0.0, 0.0))
	_take(&"water_pulse", 3)
	await _until(func() -> bool: return spikes.count_backs() > 0, 200)
	remove_abilities()
	check("a Bleeding one it freezes grows spikes", spikes.has_back(horde.agents.serials[body]) and not spikes.has_back(horde.agents.serials[clean]))
	var runner: int = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -2.7))
	await frames(12)
	check("the next to run into it takes three wounds", horde.wounds.get_count(runner) == 3 and spikes.count_backs() == 0, "%d wounds" % horde.wounds.get_count(runner))


func _test_red_icicle() -> void:
	section("Red Icicle")
	await _reset()
	_spawn_still(Vector3(0.0, 0.0, -7.0))
	_take(&"blood_spear", 3)
	await _until(func() -> bool: return spikes.all.size() >= 8 and not spikes.find_near(Vector3(0.0, 0.0, -2.0), 1.2).is_empty(), 200)
	remove_abilities()
	check("the spear leaves a row of spikes", spikes.all.size() >= 8, "%d patches" % spikes.all.size())
	var middle: Array[RedSpikes.Patch] = spikes.find_near(Vector3(0.0, 0.0, -2.0), 1.2)
	check("along its line", not middle.is_empty())


func _test_red_snow() -> void:
	section("Red Snow")
	await _reset()
	_spawn_still(Vector3(0.0, 0.0, -4.0))
	_take(&"blizzard", 3)
	await _until(func() -> bool: return _find("BlizzardStorm") != null, 200)
	silence_abilities()
	var storm: BlizzardStorm = _find("BlizzardStorm")
	storm.is_endless = true
	var patch: RedSpikes.Patch = spikes.grow(storm.global_position)
	await frames(480)
	check("spikes under the storm do not melt", patch in spikes.all)
	check("new ones grow", spikes.all.size() > 3, "%d patches" % spikes.all.size())
	storm.is_endless = false
	storm.time_left = 0.0
	await frames(400)
	check("until it ends", patch not in spikes.all)
	remove_abilities()


func _test_crimson_glacier() -> void:
	section("Crimson Glacier")
	await _reset()
	SpilledBlood.of(self).spill(Vector3(0.0, 0.0, -4.0), 2.0)
	var body: int = _spawn_still(Vector3(0.0, 0.0, -4.0))
	var brute: int = _spawn_still(Vector3(1.0, 0.0, -4.0), BRUTE)
	_take(&"crimson_glacier", 0)
	await _until(func() -> bool: return horde.bodies.has(body, HordeBodies.Flag.FLYING), 200)
	remove_abilities()
	check("the blood throws light enemies up", horde.bodies.has(body, HordeBodies.Flag.FLYING))
	await frames(20)
	check("the blood is used up", SpilledBlood.of(self).get_places(Vector3(0.0, 0.0, -4.0), 2.0).size() <= 3)
	check("a heavy one is hurt where it stands", horde.get_agent_health(brute) < TOUGH and not horde.bodies.has(brute, HordeBodies.Flag.FLYING))
	var wounds: int = horde.wounds.get_count(body)
	await frames(90)
	check("they come down on the spikes", spikes.all.size() > 8 and horde.wounds.get_count(body) > wounds, "%d patches" % spikes.all.size())
	await _reset()
	for n in 5:
		_spawn_still(Vector3(n * 0.6, 0.0, -4.0))
	_take(&"crimson_glacier", 0)
	await _until(func() -> bool: return not spikes.all.is_empty(), 200)
	remove_abilities()
	check("with no blood it draws some first", not spikes.all.is_empty())


func _test_impalers_row() -> void:
	section("Impaler's Row")
	await _reset()
	TrainingBuild.set_class(player, &"frostblood_knight", 1)
	var way: Vector3 = SkillAim.get_flat_direction(player)
	await _press()
	var row: StakeRow = _find("StakeRow")
	check("a row of stakes stands", row != null)
	var runner: int = _spawn_still(OPEN_GROUND + way * 2.4)
	var brute: int = _spawn_still(OPEN_GROUND + way * 2.4 + way.cross(Vector3.UP) * 3.0, BRUTE)
	await frames(20)
	check("a normal enemy hangs on it", row.count_hanging() == 1 and horde.bodies.has(runner, HordeBodies.Flag.HANGING))
	check("a heavy one breaks through with three wounds", horde.wounds.get_count(brute) == 3, "%d wounds" % horde.wounds.get_count(brute))
	await frames(300)
	check("it breaks after five seconds", _find("StakeRow") == null)
	await frames(60)
	check("and lets them go", not horde.bodies.has(runner, HordeBodies.Flag.HANGING))
	await clear_horde()
	await _press()
	row = _find("StakeRow")
	for n in 40:
		_spawn_still(OPEN_GROUND + way * (2.2 + (n % 2) * 0.4) + way.cross(Vector3.UP) * (n * 0.22 - 4.3))
	await _until(func() -> bool: return _find("StakeRow") == null, 90)
	check("or when twenty hang on it", _find("StakeRow") == null)


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"frostblood_knight", 3)
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var far: int = _spawn_still(OPEN_GROUND + way * 9.0)
	await _press()
	(_find("StakeRow") as StakeRow).time_left = 0.1
	await frames(60)
	check("Epic: the stakes fly on and wound", horde.wounds.get_count(far) >= 2, "%d wounds" % horde.wounds.get_count(far))
	await _reset()
	TrainingBuild.set_class(player, &"frostblood_knight", 5)
	for n in 30:
		_spawn_still(OPEN_GROUND + Vector3(cos(n * 0.21), 0.0, sin(n * 0.21)) * (3.0 + n % 2))
	await _press()
	await frames(20)
	var row: StakeRow = _find("StakeRow")
	check("Mythic: a ring that holds more than twenty", row != null and row.caught > 20, "%d" % (row.caught if row != null else -1))
	SpilledBlood.of(self).spill(OPEN_GROUND + Vector3(8.0, 0.0, 0.0), 1.0)
	row.time_left = 0.05
	await _until(func() -> bool: return not spikes.find_near(OPEN_GROUND + Vector3(8.0, 0.0, 0.0), 1.5).is_empty(), 90)
	check("the blood around it erupts", not spikes.find_near(OPEN_GROUND + Vector3(8.0, 0.0, 0.0), 1.5).is_empty())
	TrainingBuild.clear_class(player)


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"red_ice")
	await clear_horde()
	SpilledBlood.of(self).drink(Vector3.ZERO, 100.0)
	place(OPEN_GROUND)
	await frames(4)
	spikes = RedSpikes.of(self)
	spikes.all.clear()


func _take(id: StringName, tier: int) -> void:
	TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _press() -> void:
	await frames(3)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()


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
