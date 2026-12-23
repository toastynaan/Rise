extends "res://tests/void_harness.gd"
## Tests the World Cut Fusion (Void + Blade): the line that lets the room
## slip, the three transformations, The Open Armory, The Divide and the class
## line.
## Run with: tests/run_all.sh world_cut

const SPOT: Vector3 = Vector3(0.0, 0.0, -3.0)
const _MINE: Array[String] = ["RoomGap", "ArmoryVolley", "SingleFile", "SpaceTear", "RoomSlip"]

var rule: WorldCutRule:
	get:
		return WorldCutRule.find(player)


func _run_tests() -> void:
	await _test_rule()
	await _test_limits()
	await _test_single_file()
	await _test_both_sides()
	await _test_two_circles()
	await _test_armory()
	await _test_divide()
	await _test_near_walls()
	await _test_class_line()


func _test_rule() -> void:
	section("One cut on three Corrupted enemies cuts the room")
	await _start()
	var line: Array[int] = []
	for n in 3:
		line.append(_spawn_still(SPOT + Vector3(0.0, 0.0, -1.5 * n)))
	var left: int = _spawn_still(SPOT + Vector3(-2.5, 0.0, -1.0))
	var right: int = _spawn_still(SPOT + Vector3(2.5, 0.0, -1.0))
	var brute: int = _spawn_brute(SPOT + Vector3(3.5, 0.0, -2.0))
	horde.agents.speeds[brute] = 0.0
	var far: int = _spawn_still(SPOT + Vector3(9.0, 0.0, 0.0))
	await frames(2)
	var hit: HitInfo = _make_cut(20.0)
	for index in line:
		horde.damage_agent(index, hit, Vector3.FORWARD)
	await frames(3)
	check("clean enemies open nothing", rule.line_count == 0)
	for index in line:
		rift.corrupt(index, 5.0, 0.0)
	hit = _make_cut(20.0)
	horde.damage_agent(line[0], hit, Vector3.FORWARD)
	horde.damage_agent(line[0], hit, Vector3.FORWARD)
	horde.damage_agent(line[1], hit, Vector3.FORWARD)
	await frames(3)
	check("two of them open nothing", rule.line_count == 0)
	var places: Dictionary = _get_places()
	var before: float = _loss(line[2])
	hit = _make_cut(20.0)
	for index in line:
		horde.damage_agent(index, hit, Vector3.FORWARD)
	await frames(14)
	check("three open a line", rule.line_count == 1)
	check("who stands on it is cut again", _loss(line[2]) - before > 38.0, "%.0f damage" % (_loss(line[2]) - before))
	check("the left slides 4 m forward", absf(_moved(places, left).z + 4.0) < 0.5, "%s" % _moved(places, left))
	check("the right slides 4 m back", absf(_moved(places, right).z - 4.0) < 0.5, "%s" % _moved(places, right))
	check("a brute does not slide", _moved(places, brute).length() < 0.3)
	check("nobody far from the line does", _moved(places, far).length() < 0.3)
	check("all of them stand on open floor", _is_everybody_safe())


func _test_limits() -> void:
	section("Its limits")
	await _start()
	for n in 70:
		_spawn_still(SPOT + _around(n, 70, 1.0 + 3.5 * (n % 5) / 5.0))
	await frames(2)
	for again in 3:
		_cut_all(_make_cut(1.0))
		await frames(20)
	check("one line in four seconds", rule.line_count == 1, "%d" % rule.line_count)
	check("it moves 40 at most", rule.last_moved <= 40 and rule.last_moved > 25, "%d" % rule.last_moved)
	rule.make_ready()
	_cut_all(_make_cut(1.0))
	await frames(4)
	check("then the next one opens", rule.line_count == 2)
	rule.make_ready()
	var blow: HitInfo = _make_cut(1.0)
	blow.kind = HitInfo.Kind.BLUNT
	_cut_all(blow)
	var echo: HitInfo = _make_cut(1.0)
	echo.is_secondary = true
	_cut_all(echo)
	await frames(4)
	check("a blow or a side effect opens none", rule.line_count == 2)
	var knight: BigEnemy = _add_boss(player.global_position + Vector3(0.0, 0.0, -9.0))
	knight.get_node("AI").set_physics_process(false)
	await frames(2)
	var stood: Vector3 = knight.global_position
	var health: float = knight.health.get_current_health()
	rule.slip(stood, Vector3.FORWARD, 12.0, _make_cut(15.0))
	await frames(12)
	check("a boss on the line is cut and stays", knight.health.get_current_health() < health and RiftSpots.flat_distance(knight.global_position, stood) < 0.3)
	knight.queue_free()
	var listeners: int = rift.hit_listeners.size()
	player.traits.remove(&"world_cut")
	await frames(3)
	check("without the Fusion the rule is gone", rule == null and rift.hit_listeners.size() == listeners - 1)


func _test_single_file() -> void:
	section("Single File")
	await _start()
	var shared: int = SingleFile.shared_count
	for n in 24:
		_spawn_still(Vector3(0.0, 0.0, -5.0) + _around(n, 24, 1.0 + n % 3))
	_take(&"spatial_collapse", 3, 0, 0)
	for again in 3:
		var before: int = _count_files()
		check("collapse %d folds them into a line" % (again + 1), await _wait_for(func() -> bool: return _count_files() > before and _get_width() < 1.2, 600), "%.1f m wide" % _get_width())
		var losses: float = _sum_losses()
		horde.damage_agent(0, _make_cut(10.0), Vector3.FORWARD)
		await frames(12)
		check("a cut on one lands on all", _sum_losses() - losses >= 220.0, "%.0f damage" % (_sum_losses() - losses))
		check("the line is safe", _is_everybody_safe())
		await _wait_for(func() -> bool: return _count_files() == 0, 200)
	# Twin Collapse makes two lines, so a cut may be shared in both.
	check("the cuts were shared", SingleFile.shared_count - shared in range(3, 7), "%d" % (SingleFile.shared_count - shared))


func _test_both_sides() -> void:
	section("From Both Sides")
	await _start()
	_hold_crowd(SPOT, 12, 1.5)
	await frames(2)
	var slash: Ability = _take(&"severing_slash", 3, 0, 0)
	for again in 3:
		check("slash %d is answered by a wave that flies home" % (again + 1), await _wait_for(_has_two_ways, 400))
		await _wait_for(func() -> bool: return _find_all("SlashWave").is_empty(), 60)
	slash.queue_free()
	await _start()
	var near: int = _spawn_still(Vector3(0.0, 0.0, -2.0))
	var wave: SlashWave = SlashWave.new()
	arena.add_child(wave)
	wave.launch(OPEN_GROUND + Vector3.UP, Vector3.FORWARD, _make_cut(0.0))
	FarWave.send(player, wave, OPEN_GROUND, Vector3.FORWARD, _make_cut(40.0))
	await frames(20)
	check("the second hits half as hard", absf(_loss(near) - 20.0) < 1.0, "%.0f damage" % _loss(near))


func _test_two_circles() -> void:
	section("Two Circles")
	await _start()
	var brute: int = _spawn_brute(OPEN_GROUND + Vector3(0.0, 0.0, -13.0))
	horde.agents.speeds[brute] = 0.0
	_take(&"blade_orbit", 3, 0, 0)
	await frames(200)
	check("blades cut a brute 13 m away", _loss(brute) > 10.0, "%.0f damage" % _loss(brute))
	var serial: int = horde.agents.serials[brute]
	horde.agents.healths[brute] = 1.0
	await _wait_for(func() -> bool: return horde.agents.find(serial) == -1, 200)
	await frames(60)
	var blades: Array[Node] = _find_all("OrbitBlade")
	var are_home: bool = blades.all(func(blade: Node) -> bool: return RiftSpots.flat_distance((blade as OrbitBlade).global_position, player.global_position) < 8.0)
	check("with nobody left they all come home", are_home and not blades.is_empty())


func _test_armory() -> void:
	section("The Open Armory")
	await _start()
	for n in 24:
		_spawn_still(OPEN_GROUND + _around(n, 24, 7.0))
	var ability: Ability = _take(&"open_armory", 0, 0, 0)
	for again in 3:
		var losses: Dictionary = _get_losses()
		check("volley %d leaves" % (again + 1), await _wait_for(func() -> bool: return not _find_all("ArmoryVolley").is_empty(), 700))
		await frames(66)
		check("twelve enemies are hit", _count_hurt(losses) >= 12, "%d" % _count_hurt(losses))
		var pinned: int = 0
		for index in horde.get_count():
			pinned += int(horde.bodies.has(index, HordeBodies.Flag.DOWN) or horde.bodies.has(index, HordeBodies.Flag.HELD))
		check("and pinned", pinned >= 10, "%d" % pinned)
		check("the swords come back", await _wait_for(func() -> bool: return _find_all("ArmoryVolley").is_empty(), 200))
		ability.set("_cooldown_left", 0.1)
		# Long enough for the guard of a held enemy to run out.
		await frames(200)
		ability.set("_cooldown_left", 0.03)
	await _start()
	var brute: int = _spawn_brute(OPEN_GROUND + Vector3(0.0, 0.0, -8.0))
	var between: int = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
	horde.agents.speeds[brute] = 0.0
	_take(&"open_armory", 0, 0, 0)
	await frames(200)
	check("a lone brute takes four, there and back", _loss(brute) > 17.0 * 4.0, "%.0f damage" % _loss(brute))
	check("who stands between is cut on the way back", _loss(between) > 17.0 + 8.0, "%.0f damage" % _loss(between))


func _test_divide() -> void:
	section("The Divide")
	await _start()
	TrainingBuild.set_class(player, &"riftblade", 1)
	await frames(3)
	check("Riftblade carries The Divide", player.skills.get_skill(PRIMARY).definition.id == &"the_divide")
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var side: Vector3 = ahead.cross(Vector3.UP)
	for again in 3:
		await clear_horde()
		for n in 50:
			_spawn_common(OPEN_GROUND + ahead * (2.5 + 0.25 * n) + side * (0.4 if n % 2 == 0 else -0.4))
		var beside: int = _spawn_still(OPEN_GROUND + ahead * 6.0 + side * 3.0)
		var brute: int = _spawn_brute(OPEN_GROUND + ahead * 7.0 + side * 1.0)
		horde.agents.speeds[brute] = 0.0
		await frames(2)
		var width: float = side.dot(horde.agents.positions[beside] - OPEN_GROUND)
		var brute_serial: int = horde.agents.serials[brute]
		var beside_serial: int = horde.agents.serials[beside]
		_press()
		await frames(40)
		var gap: RoomGap = _find_all("RoomGap")[0] as RoomGap
		check("press %d: 40 hang in the gap at most" % (again + 1), gap.caught.size() == 40, "%d" % gap.caught.size())
		var sunk: int = 0
		for serial in gap.caught:
			var index: int = horde.agents.find(serial)
			sunk += int(index != -1 and horde.agents.positions[index].y < -0.4)
		check("below the edge of the floor", sunk >= 38, "%d" % sunk)
		if again == 0:
			beside = horde.agents.find(beside_serial)
			check("the floor beside it is drawn apart", side.dot(horde.agents.positions[beside] - OPEN_GROUND) > width + 0.8)
		check("it shuts", await _wait_for(func() -> bool: return not is_instance_valid(gap) or gap.caught.is_empty(), 180))
		await frames(4)
		check("and cuts them in two", horde.get_count() <= 13, "%d left" % horde.get_count())
		brute = horde.agents.find(brute_serial)
		check("a brute is cut but lives", brute != -1 and _loss(brute) > 60.0)
		check("nobody is left under the floor", _is_everybody_safe())
		await frames(40)
	await clear_horde()
	var knight: BigEnemy = _add_boss(OPEN_GROUND + ahead * 6.0)
	await frames(2)
	var health: float = knight.health.get_current_health()
	_press()
	await frames(6)
	check("a boss stops at the edge", knight.status.rift_pace == 0.0)
	await frames(40)
	check("for half a second", knight.status.rift_pace == 1.0)
	await frames(110)
	check("and is cut if it stays", knight.health.get_current_health() < health)
	knight.queue_free()


func _test_near_walls() -> void:
	section("Close to walls")
	await _start()
	TrainingBuild.set_class(player, &"riftblade", 5)
	var rig: CameraRig = player.get_node("CameraPivot")
	var spots: Array[Vector3] = [Vector3(-14.0, 0.0, -14.0), Vector3(14.0, 0.0, 14.0), Vector3(0.0, 0.0, 18.0), Vector3(-18.0, 0.0, 0.0)]
	var is_safe: bool = true
	var has_way: bool = true
	for n in spots.size():
		var spot: Vector3 = RiftSpots.find_open(horde, spots[n], 6.0)
		if not spot.is_finite():
			spot = OPEN_GROUND
		await clear_horde()
		await place(spot)
		rig.set_look_angles(TAU * n / 4.0 + 0.4, deg_to_rad(-20.0))
		await frames(3)
		for k in 60:
			var at: Vector3 = spot + _around(k, 60, 2.0 + 5.0 * (k % 4) / 4.0)
			if horde.nav.is_walkable_at(at):
				_spawn_common(at)
		await frames(3)
		_press()
		await frames(10)
		var gaps: Array[Node] = _find_all("RoomGap")
		if not gaps.is_empty():
			var gap: RoomGap = gaps[0]
			has_way = has_way and (gap.from.distance_to(gap.to) <= 4.01 or horde.nav.is_walkable_at(gap.to + (gap.to - gap.from).normalized() * 2.0))
		await frames(180)
		is_safe = is_safe and _is_everybody_safe()
	check("everybody still stands on open floor", is_safe)
	check("the gap leaves a way around its end", has_way)
	rig.set_look_angles(0.0, deg_to_rad(-20.0))


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _start()
		TrainingBuild.set_class(player, &"riftblade", tier)
		await frames(3)
		var ahead: Vector3 = SkillAim.get_flat_direction(player)
		var side: Vector3 = ahead.cross(Vector3.UP)
		var serials: Array[int] = []
		for n in 16:
			_spawn_common(OPEN_GROUND + ahead * (5.0 + 0.6 * n) + side * 2.8)
			serials.append(horde.agents.serials[horde.get_count() - 1])
		await frames(2)
		rule.line_count = 0
		_press()
		await frames(125)
		var left: int = 0
		for serial in serials:
			left += int(horde.agents.find(serial) != -1)
		check("tier %d: the floor beside the gap goes in: %s" % [tier, tier >= 3], (left <= 4) == (tier >= 3), "%d of 16 left" % left)
		await frames(40)
		check("tier %d: %d lines cross it" % [tier, 3 if tier == 5 else 0], rule.line_count == (3 if tier == 5 else 0), "%d" % rule.line_count)
	check("it ends as The Edge of the World", player.classes.get_display_name() == "The Edge of the World")
	await _start()


## A common enemy that stands still and outlives one cut.
func _spawn_common(at: Vector3) -> void:
	horde.spawn(0, at)
	var index: int = horde.get_count() - 1
	horde.agents.speeds[index] = 0.0
	horde.agents.healths[index] = 200.0
	horde.agents.max_healths[index] = 200.0


## An ability with this Fusion's transformation, about to fire.
func _take(id: StringName, tier: int, form: int, rank: int) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, tier, form, rank, true)
	ability.set("_cooldown_left", 0.03)
	return ability


func _start() -> void:
	for kind in _MINE:
		for node in _find_all(kind):
			node.free()
	await _reset()
	TrainingBuild.unlock_fusion(player, &"world_cut")
	player.traits.add(&"world_cut")
	await frames(4)
	rule.make_ready()
	rule.line_count = 0


func _press() -> void:
	player.skills.get_skill(PRIMARY).make_ready()
	player.skills.press(PRIMARY)


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _make_cut(damage: float) -> HitInfo:
	var hit: HitInfo = _make_hit(damage)
	hit.kind = HitInfo.Kind.CUT
	return hit


func _cut_all(hit: HitInfo) -> void:
	for index in horde.get_count():
		rift.corrupt(index, 5.0, 0.0)
		horde.damage_agent(index, hit, Vector3.FORWARD)


func _loss(index: int) -> float:
	return horde.agents.max_healths[index] - horde.agents.healths[index]


func _sum_losses() -> float:
	var sum: float = 0.0
	for index in horde.get_count():
		sum += _loss(index)
	return sum


func _get_places() -> Dictionary:
	var places: Dictionary = {}
	for index in horde.get_count():
		places[horde.agents.serials[index]] = horde.agents.positions[index]
	return places


func _moved(places: Dictionary, index: int) -> Vector3:
	return horde.agents.positions[index] - places[horde.agents.serials[index]]


func _get_losses() -> Dictionary:
	var losses: Dictionary = {}
	for index in horde.get_count():
		losses[horde.agents.serials[index]] = _loss(index)
	return losses


func _count_hurt(losses: Dictionary) -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(_loss(index) > float(losses.get(horde.agents.serials[index], 0.0)) + 1.0)
	return count


func _count_files() -> int:
	return _find_all("SingleFile").size()


## How wide the crowd is, seen from the player.
func _get_width() -> float:
	var widest: float = 0.0
	var middle: Vector3 = Vector3.ZERO
	for index in horde.get_count():
		middle += horde.agents.positions[index] / horde.get_count()
	var way: Vector3 = RiftSpots.flat(middle - player.global_position).normalized()
	for index in horde.get_count():
		widest = maxf(widest, absf((horde.agents.positions[index] - middle).dot(way.cross(Vector3.UP))))
	return widest * 2.0


func _has_two_ways() -> bool:
	var waves: Array[Node] = _find_all("SlashWave")
	for first in waves:
		for second in waves:
			if (first as SlashWave).global_basis.z.dot((second as SlashWave).global_basis.z) < -0.9:
				return true
	return false
