extends "res://tests/test_harness.gd"
## Tests the Searing Edge Fusion (Fire + Blade): lines that hang and
## ignite, the three transformations, Horizon Cut, Signature and the class
## line.
## Run with: tests/run_all.sh searing_edge

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const SPOT: Vector3 = Vector3(0.0, 0.0, -5.0)
const UP: Vector3 = Vector3(0.0, 1.0, 0.0)

var rule: SearingEdgeRule:
	get:
		return SearingEdgeRule.find(self)


func _run_tests() -> void:
	await _test_flash()
	await _test_limits()
	await _test_who_leaves_lines()
	await _test_walls()
	await _test_ring()
	await _test_split_sun()
	await _test_horizon()
	await _test_signature()
	await _test_class_line()


func _test_flash() -> void:
	section("Lines hang and ignite together")
	await _reset()
	var near: int = _spawn_still(SPOT)
	var second: int = _spawn_still(SPOT + Vector3(0.0, 0.0, -6.0))
	var far: int = _spawn_still(SPOT + Vector3(0.0, 0.0, -3.0))
	_leave(SPOT)
	await frames(50)
	_leave(SPOT + Vector3(0.0, 0.0, -6.0))
	await frames(25)
	check("nothing burns before the flash", _loss(near) == 0.0 and rule.get_count() == 2)
	await frames(30)
	check("both ignite together", _loss(near) > 3.0 and _loss(second) > 3.0 and rule.get_count() == 0, "%.0f and %.0f damage" % [_loss(near), _loss(second)])
	check("they set enemies burning", horde.status.has(near, Status.Kind.BURNING))
	check("who stands between them is spared", _loss(far) == 0.0)
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	knight.position = SPOT
	arena.add_child(knight)
	knight.get_node("AI").set_physics_process(false)
	await frames(2)
	_leave(SPOT)
	await frames(105)
	check("a boss burns too", knight.status.has(Status.Kind.BURNING))
	knight.free()


func _test_limits() -> void:
	section("Limits")
	await _reset()
	var one: int = _spawn_still(SPOT + Vector3(0.0, 0.0, -8.0))
	var many: int = _spawn_still(SPOT)
	_leave(SPOT + Vector3(0.0, 0.0, -8.0))
	for n in 39:
		_leave(SPOT)
	check("forty hang", rule.get_count() == 40)
	_leave(SPOT + Vector3(0.0, 0.0, -20.0))
	check("not more", rule.get_count() == 40)
	await _reset()
	one = _spawn_still(SPOT + Vector3(0.0, 0.0, -8.0))
	many = _spawn_still(SPOT)
	_leave(SPOT + Vector3(0.0, 0.0, -8.0))
	for n in 12:
		_leave(SPOT)
	await frames(92)
	var ratio: float = _loss(many) / maxf(_loss(one), 0.1)
	check("three lines hurt one enemy at most", ratio > 2.4 and ratio < 3.6, "%.1f times one line" % ratio)


func _test_who_leaves_lines() -> void:
	section("Cuts leave lines")
	for id: StringName in [&"severing_slash", &"crescent_slash", &"piercing_thrust", &"flying_sword", &"blade_barrage", &"sword_rain", &"cleave", &"cross_slash", &"blade_orbit", &"phantom_blades"]:
		await _reset()
		for n in 8:
			_spawn_still(OPEN_GROUND + Vector3.FORWARD.rotated(Vector3.UP, n) * 2.4)
		give(id)
		var most: int = 0
		for n in 240:
			# Phantom Blades wait for enemies the player has run past.
			if id == &"phantom_blades":
				Input.action_press("move_forward")
			await physics_frame
			most = maxi(most, rule.get_count())
		Input.action_release("move_forward")
		check(String(id), most > 0, "%d lines" % most)


func _test_walls() -> void:
	section("Closing Walls")
	await _reset()
	var left: int = _spawn_still(SPOT + Vector3(-1.2, 0.0, 0.0))
	var right: int = _spawn_still(SPOT + Vector3(1.2, 0.0, 0.0))
	SearingEdgeRule.leave_walls(self, OPEN_GROUND + UP, SPOT + UP + Vector3(0.0, 0.0, -4.0), 1.6, _make_cut())
	await frames(130)
	check("both are hurt", _loss(left) > 0.0 and _loss(right) > 0.0)
	var gap: float = horde.get_agent_position(right).x - horde.get_agent_position(left).x
	check("the walls push them together", gap < 2.0, "%.1f m apart" % gap)
	await _reset()
	_spawn_still(SPOT)
	TrainingBuild.set_ability(player, &"severing_slash", 3, 0, 0, true)
	check("Severing Slash leaves them", await _finds_line(HangingLine.Shape.WALLS))


func _test_ring() -> void:
	section("Ring Left Behind")
	await _reset()
	_spawn_still(OPEN_GROUND + Vector3(1.5, 0.0, 0.0))
	TrainingBuild.set_ability(player, &"blade_orbit", 3, 0, 0, true)
	check("Blade Orbit draws a ring", await _finds_line(HangingLine.Shape.RING))
	var ring: HangingLine = _get_line(HangingLine.Shape.RING)
	remove_abilities()
	var victim: int = _spawn_still(ring.middle - UP)
	await place(OPEN_GROUND + Vector3(12.0, 0.0, 0.0))
	await frames(100)
	check("it stays and burns who stands inside", _loss(victim) > 3.0, "%.0f damage" % _loss(victim))


func _test_split_sun() -> void:
	section("Split Sun")
	await _reset()
	TrainingBuild.set_ability(player, &"fireball", 3, 1, 0, true)
	var fireball: Ability = player.loadout.get_abilities()[0]
	fireball.set_physics_process(false)
	for k in 5:
		var middle: Vector3 = OPEN_GROUND + UP + Vector3(0.0, 0.0, -2.0 - k * 2.0)
		SearingEdgeRule.leave(self, middle - Vector3(7.0, 0.0, 0.0), middle + Vector3(7.0, 0.0, 0.0), _make_cut())
	fireball.call("_launch", Vector3.FORWARD)
	var most: int = 0
	for n in 60:
		await physics_frame
		var in_flight: int = 0
		for shot in _find_nodes("FireShot"):
			in_flight += int(not shot.is_queued_for_deletion())
		most = maxi(most, in_flight)
	check("one becomes eight, and no more", most == 8, "%d" % most)


func _test_horizon() -> void:
	section("Horizon Cut")
	await _reset()
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var side: Vector3 = way.cross(Vector3.UP)
	var victims: Array[int] = []
	for across: float in [-7.0, 0.0, 7.0]:
		victims.append(_spawn_still(OPEN_GROUND + way * 6.0 + side * across))
	var behind: int = _spawn_still(OPEN_GROUND - way * 3.0)
	give(&"horizon_cut")
	var line: bool = await _finds_line(HangingLine.Shape.LINE)
	check("it cuts everyone in front", victims.all(func(index: int) -> bool: return _loss(index) > 5.0))
	check("and nobody behind", _loss(behind) == 0.0)
	check("its line hangs across the room", line and _longest() > 8.0, "%.0f m" % _longest())
	# Eight meters from a wall it stops there.
	await _reset()
	var to_wall: float = 0.0
	while horde.nav.is_walkable_at(OPEN_GROUND + side * to_wall) and to_wall < 60.0:
		to_wall += 0.5
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(atan2(-side.x, -side.z), -0.3)
	var stand: Vector3 = OPEN_GROUND + side * (to_wall - 8.0)
	await place(stand)
	_spawn_still(stand + side * 4.0)
	give(&"horizon_cut")
	await _finds_line(HangingLine.Shape.LINE)
	var furthest: float = 0.0
	if rule.hanging != null:
		for left in rule.hanging.lines:
			if absf((left.middle - stand).dot(way)) < 3.0:
				furthest = maxf(furthest, (left.middle - stand).dot(side))
	check("a wall stops it", furthest > 2.0 and furthest < 9.0, "%.1f m" % furthest)
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(0.0, -0.3)


func _test_signature() -> void:
	section("Signature")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"signature"))
	var aim: Vector3 = SkillAim.get_ground_point(player, 22.0)
	var middle: int = _spawn_still(aim)
	await _press()
	await frames(20)
	check("with nothing hanging it stamps a cross", _loss(middle) > 40.0, "%.0f damage" % _loss(middle))
	await _reset()
	# Two short lines four meters apart are eight apart in the copy.
	var ends: Array[int] = [_spawn_still(aim + Vector3(4.0, 0.0, 0.0)), _spawn_still(aim - Vector3(4.0, 0.0, 0.0))]
	middle = _spawn_still(aim)
	for x: float in [-2.0, 2.0]:
		SearingEdgeRule.leave(self, Vector3(x, 1.0, 30.0), Vector3(x, 1.0, 32.0), _make_cut())
	await _press()
	check("the copy is twice the size", _loss(ends[0]) > 20.0 and _loss(ends[1]) > 20.0 and _loss(middle) == 0.0)
	check("and the pattern still hangs", rule.get_count() == 2)


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"infernal_swordsman", 3)
	check("Cinder Blademaster carries Signature", player.classes.get_display_name() == "Cinder Blademaster" and player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"signature")
	_leave(SPOT)
	await frames(100)
	check("its lines burn on the floor", FirePatches.find(self).find_from(&"cinder_lines").size() >= 2)
	for tier: int in [4, 5]:
		await _reset()
		TrainingBuild.set_class(player, &"infernal_swordsman", tier)
		await frames(3)
		var flashes: int = rule.flash_count
		# Only the turned line reaches this one.
		var victim: int = _spawn_still(SPOT + Vector3(0.0, 0.0, -2.0))
		_leave(SPOT)
		await frames(150)
		check("tier %d: the line ignites %s" % [tier, "twice" if tier == 5 else "once"], rule.flash_count - flashes == tier - 3 and (_loss(victim) > 3.0) == (tier == 5))
	check("it ends as The Sun's Edge", player.classes.get_display_name() == "The Sun's Edge")
	await _reset()


func _leave(middle: Vector3) -> void:
	SearingEdgeRule.leave(self, middle + UP - Vector3(2.5, 0.0, 0.0), middle + UP + Vector3(2.5, 0.0, 0.0), _make_cut())


func _make_cut() -> HitInfo:
	return player.offense.make_hit(HitInfo.Kind.CUT, 10.0, 0.0)


func _press() -> void:
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).make_ready()
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(20)


## Waits up to four seconds for a hanging line of a shape.
func _finds_line(shape: HangingLine.Shape) -> bool:
	for n in 240:
		await physics_frame
		if _get_line(shape) != null:
			return true
	return false


func _get_line(shape: HangingLine.Shape) -> HangingLine:
	if rule.hanging != null:
		for line in rule.hanging.lines:
			if line.shape == shape:
				return line
	return null


func _longest() -> float:
	var longest: float = 0.0
	if rule.hanging != null:
		for line in rule.hanging.lines:
			longest = maxf(longest, line.get_length())
	return longest


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _loss(index: int) -> float:
	return TOUGH - horde.agents.healths[index]


func _find_nodes(type_name: String) -> Array[Node]:
	return arena.find_children("*", type_name, false, false)


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"searing_edge")
	await clear_horde()
	await place(OPEN_GROUND)
	FirePatches.find(self).put_out_near(Vector3.ZERO, 200.0)
	await frames(160)
