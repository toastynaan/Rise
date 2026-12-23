extends "res://tests/test_harness.gd"
## Tests Sword Dominion (Blade + Force): the rule, Heaven Sword, the three
## transformations, Ten Thousand Swords and the Sword Emperor's steps.
## Run with: tests/run_all.sh sword_dominion

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const KNIGHT: PackedScene = preload("res://scenes/enemies/knight.tscn")


func _run_tests() -> void:
	await _test_without_the_fusion()
	TrainingBuild.unlock_fusion(player, &"sword_dominion")
	await frames(3)
	await _test_thrown_bodies()
	await _test_blades_at_a_well()
	await _test_hovering_court()
	await _test_thresher()
	await _test_heaven_sword()
	await _test_class_skill()
	await _test_class_steps()


func _test_without_the_fusion() -> void:
	section("Without the Fusion")
	await _reset()
	await _throw_through_a_line()
	check("a thrown body cuts nobody on its way", horde.bodies.force.flight.cut_count == 0)
	check("the card is not offered", not level_up.dealer.call("_can_offer", player.ability_pool.find(&"heaven_sword")))


func _test_thrown_bodies() -> void:
	section("Thrown bodies")
	await _reset()
	await _throw_through_a_line()
	check("a body slices six on its way and no more", _count_hurt() == 7, "%d hurt, with itself, %d on the way, landed at %s" % [_count_hurt(), horde.bodies.force.flight.cut_count, horde.agents.positions[horde.get_count() - 1]])
	check("who is sliced is not thrown", _count_flag(HordeBodies.Flag.FLYING) == 0)

	await _reset()
	var knight: BigEnemy = _add_boss(Vector3(0.0, 0.0, -10.0))
	await _throw_through_a_line(0)
	check("it cuts a boss it passes", knight.health.get_ratio() < 1.0)
	knight.queue_free()

	await _reset()
	for n in 30:
		var index: int = spawn_tough(Vector3(-15.0 + n, 0.0, -6.0))
		horde.bodies.force.throw(index, Vector3(0.0, 9.0, -12.0), 10.0, &"test")
	await frames(3)
	check("at most twelve cut on their way", int(horde.bodies.force.flight.call("_count_cutting")) == FlightCuts.MAX_BODIES)

	for is_flat: bool in [false, true]:
		await _reset()
		for n in 4:
			spawn_tough(Vector3(1.2, 0.0, -6.0 - n))
		if is_flat:
			TrainingBuild.set_ability(player, &"telekinetic_grasp", 3, 0, 1, true)
			horde.bodies.force.flight.flat_source = &"telekinetic_grasp"
			silence_abilities()
		var body: int = spawn_tough(Vector3(0.0, 0.0, -4.0))
		horde.bodies.force.lob(body, Vector3(0.0, 0.0, -14.0), 10.0, 0.1, &"telekinetic_grasp")
		await frames(20)
		if is_flat:
			check("Spinning Throw reaches 1.5 m to the side", _count_hurt() >= 4, "%d hurt" % _count_hurt())
			check("the body lies flat", absf(absf(horde.agents.tilts[body]) - PI * 0.5) < 0.1)
		else:
			check("an ordinary body does not", _count_hurt() == 0, "%d hurt" % _count_hurt())
	await frames(60)
	remove_abilities()

	await _reset()
	for n in 12:
		spawn_tough(Vector3(4.0 * cos(n), 0.0, 3.0 + 4.0 * sin(n)))
	for n in 6:
		spawn_tough(Vector3(-1.0 + n % 3, 0.0, -9.0))
	horde.bodies.force.flight.flat_source = &""
	TrainingBuild.set_ability(player, &"telekinetic_grasp", 3, 0, 0, true)
	await frames(80)
	check("Telekinetic Grasp throws them so by itself", horde.bodies.force.flight.flat_source == &"telekinetic_grasp" and player.damage_log.get_amount(&"telekinetic_grasp") > 0.0)
	remove_abilities()


func _test_blades_at_a_well() -> void:
	section("Blades at a well")
	await _reset()
	for n in 6:
		spawn_tough(Vector3(0.0, 0.0, -9.0) + Vector3(cos(n), 0.0, sin(n)) * 1.4)
	for form in 2:
		var has_court: bool = form == 1
		var orbit: Ability = TrainingBuild.set_ability(player, &"blade_orbit", 3, 0, 5, has_court)
		var before: float = player.damage_log.get_amount(&"blade_orbit")
		var well: WellField = WellField.new()
		well.duration = 0.8
		arena.add_child(well)
		well.global_position = Vector3(0.0, 0.0, -9.0)
		await frames(40)
		var center: Vector3 = orbit.get("_center")
		check("blades fly to an open well%s" % (" from the Court too" if has_court else ""), center.distance_to(well.global_position) < 1.0 and player.damage_log.get_amount(&"blade_orbit") > before)
		await frames(50)
		center = orbit.get("_center")
		check("and return", center.distance_to(player.global_position) < 0.5)
	remove_abilities()


func _test_hovering_court() -> void:
	section("Hovering Court")
	await _reset()
	var standing: int = spawn_tough(Vector3(1.2, 0.0, 3.0))
	horde.agents.speeds[standing] = 0.0
	var lying: int = spawn_tough(Vector3(0.0, 0.0, -4.0))
	horde.agents.speeds[lying] = 0.0
	TrainingBuild.set_ability(player, &"blade_orbit", 3, 0, 8, true)
	await frames(50)
	check("the blades leave who stands alone", _count_hurt() == 0, "%d hurt" % _count_hurt())
	horde.bodies.put_down(lying)
	await frames(40)
	check("and cut who lies on the floor", horde.get_agent_health(lying) < TOUGH and horde.get_agent_health(standing) >= TOUGH)
	await clear_horde()
	var knight: BigEnemy = _add_boss(Vector3(0.0, 0.0, -4.0))
	await frames(60)
	check("they go for a boss when nobody lies down", knight.health.get_ratio() < 1.0)
	knight.queue_free()
	remove_abilities()


func _test_thresher() -> void:
	section("Thresher")
	await _reset()
	for n in 14:
		spawn_tough(Vector3(0.0, 0.0, -6.0) + Vector3(cos(n), 0.0, sin(n)) * (0.5 + 0.12 * n))
	horde.spawn(1, Vector3(0.5, 0.0, -6.0))
	var brute: int = horde.get_count() - 1
	horde.agents.healths[brute] = TOUGH
	horde.agents.max_healths[brute] = TOUGH
	var ability: Ability = TrainingBuild.set_ability(player, &"gravity_well", 3, 0, 0, true)
	ability.set("_cooldown_left", 0.0)
	await frames(45)
	var before: Vector3 = horde.get_agent_position(0)
	var well: WellField = get_tree().get_first_node_in_group(WellField.GROUP) as WellField
	await frames(12)
	var travelled: float = before.distance_to(horde.get_agent_position(0))
	check("bodies swing around the middle", well != null and travelled > 0.6 and horde.bodies.has(0, HordeBodies.Flag.HANGING), "%.1f m in 0.2 s" % travelled)
	await frames(30)
	check("through the swords", _count_hurt() >= 14, "%d of 15 cut" % _count_hurt())
	check("the heavy one is cut but not swung", horde.get_agent_health(brute) < TOUGH and not horde.bodies.has(brute, HordeBodies.Flag.HANGING))
	silence_abilities()
	await frames(300)
	check("they are let go when it closes", _count_flag(HordeBodies.Flag.HANGING) == 0)
	remove_abilities()

	await _reset()
	for n in 10:
		spawn_tough(Vector3(0.0, 0.0, -6.0) + Vector3(cos(n), 0.0, sin(n)))
	ability = TrainingBuild.set_ability(player, &"gravity_well", 4, 1, 0, true)
	ability.set("_cooldown_left", 0.0)
	await frames(60)
	silence_abilities()
	await frames(420)
	remove_abilities()
	check("at Legendary it still ends in a Falling Sky", player.damage_log.get_amount(&"gravity_well") > 0.0)


func _test_heaven_sword() -> void:
	section("Heaven Sword")
	await frames(60)
	await _reset()
	for n in 8:
		var index: int = spawn_tough(player.global_position + player.get_facing_direction() * (2.0 + n))
		horde.agents.speeds[index] = 0.0
	give(&"heaven_sword")
	await frames(50)
	var sword: HangingSword = _find_sword()
	check("a sword hangs over the player", sword != null and sword.global_position.y > 3.0 and _count_hurt() == 0)
	for n in 5:
		(player.get_node("Jump") as PlayerJump).request()
		await frames(75)
		if n == 0:
			check("it falls where the player lands", _count_hurt() == 8, "%d of 8 cut" % _count_hurt())
	check("four times at most", not is_instance_valid(sword) or sword.fall_count == 4, "%d" % (sword.fall_count if is_instance_valid(sword) else -1))
	remove_abilities()
	await frames(5)

	await _reset()
	spawn_tough(player.global_position + player.get_facing_direction() * 4.0)
	horde.agents.speeds[0] = 0.0
	give(&"heaven_sword")
	await frames(400)
	check("without a jump it waits", _count_hurt() == 0)
	await frames(190)
	check("and falls once at the end", _count_hurt() == 1 and _find_sword() == null, "%d %s" % [_count_hurt(), _find_sword()])
	remove_abilities()

	var wall: BreakableWall = arena.get_node("BreakableA")
	await _reset()
	await place(wall.global_position + Vector3(0.0, 0.0, 5.0))
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(0.0, -0.1)
	horde.agents.speeds[spawn_tough(player.global_position + Vector3(0.0, 0.0, -2.0))] = 0.0
	give(&"heaven_sword")
	await frames(600)
	check("it breaks a marked wall in front", wall.is_broken())
	remove_abilities()


func _test_class_skill() -> void:
	section("Ten Thousand Swords")
	await _reset()
	TrainingBuild.set_class(player, &"sword_emperor", 2)
	await frames(2)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	check("the class brings it and keeps Flash Step", skill.definition.id == &"ten_thousand_swords" and player.skills.has_equipped(player.ability_pool.find(&"flash_step")))
	var rig: CameraRig = player.get_node("CameraPivot")
	rig.set_look_angles(0.0, -0.35)
	var ahead: int = spawn_tough(Vector3(0.0, 0.0, -3.0))
	var aside: int = spawn_tough(Vector3(10.0, 0.0, 3.0))
	for n in 5:
		spawn_tough(Vector3(10.0 + n, 0.0, 1.0 + n))
	for index in horde.get_count():
		horde.agents.speeds[index] = 0.0
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(80)
	check("the flock flies where the camera looks", horde.get_agent_health(ahead) < TOUGH and horde.get_agent_health(aside) >= TOUGH)
	rig.set_look_angles(-PI * 0.5, -0.2)
	await frames(100)
	check("and follows it", horde.get_agent_health(aside) < TOUGH, "head %s aside %s" % [_find_flock().get("_head"), horde.get_agent_position(aside)])
	await frames(120)
	check("it is over after four seconds", _find_flock() == null)
	var cuts: float = (TOUGH - horde.get_agent_health(ahead)) / (skill.value("damage") * player.stats.get_damage_multiplier(Schools.School.BLADE))
	check("twice a second at most", cuts <= 9.0 * 1.5, "%.1f cuts' worth" % cuts)


func _test_class_steps() -> void:
	section("Sword Emperor")
	await _reset()
	TrainingBuild.set_class(player, &"sword_emperor", 5)
	await frames(2)
	check("the class has its last name", player.classes.get_display_name() == "The Sword Throne", player.classes.get_display_name())
	var rig: CameraRig = player.get_node("CameraPivot")
	rig.set_look_angles(0.0, -0.35)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	check("Without Rest: 40% sooner", is_equal_approx(skill.get_cooldown_ratio(), 0.6))
	await frames(320)
	check("Second Flock flies on after four seconds", _find_flock() != null and _find_flock().is_flying())
	await frames(90)
	var fallen: FallenSwords = skill.get("_fallen")
	check("the swords stay in the floor", is_instance_valid(fallen))
	var middle: Vector3 = Vector3.ZERO
	for place: Transform3D in fallen.get("_planted"):
		middle += place.origin / 40.0
	var between: int = spawn_tough(middle.lerp(player.global_position, 0.5))
	horde.agents.speeds[between] = 0.0
	await frames(30)
	check("and wait there", is_instance_valid(fallen) and _count_hurt() == 0)
	var before: float = player.damage_log.get_amount(&"ten_thousand_swords")
	player.offense.report_cut(Vector3.FORWARD)
	await frames(100)
	check("the next Blade ability calls them back through the crowd", player.damage_log.get_amount(&"ten_thousand_swords") > before and not is_instance_valid(fallen))

	await _reset()
	await place(Vector3(-34.0, 0.0, 0.0))
	horde.spawn(0, Vector3(-37.0, 0.0, 0.0))
	var cut: HitInfo = skill.call("_make_cut")
	cut.damage = 1000.0
	horde.damage_agent(0, cut, Vector3.LEFT)
	await frames(30)
	var pins: WallPins = arena.get_children().filter(func(node: Node) -> bool: return node is WallPins).pop_back()
	check("Second Flock pins a kill to the wall", pins != null and pins.get_count() == 1)
	TrainingBuild.clear_class(player)


## Throws one body over a line of `count` others, 1 m apart.
func _throw_through_a_line(count: int = 9) -> void:
	for n in count:
		horde.agents.speeds[spawn_tough(Vector3(0.0, 0.0, -6.0 - n))] = 0.0
	var body: int = spawn_tough(Vector3(0.0, 0.0, -4.0))
	horde.bodies.force.lob(body, Vector3(0.0, 0.0, -17.0), 10.0, 0.1, &"test")
	await frames(60)


func _reset() -> void:
	release_all()
	await clear_horde()
	await place(OPEN_GROUND)


func _add_boss(at: Vector3) -> BigEnemy:
	var knight: BigEnemy = KNIGHT.instantiate() as BigEnemy
	arena.add_child(knight)
	knight.global_position = at
	knight.set_physics_process(false)
	return knight


func _find_sword() -> HangingSword:
	return arena.get_children().filter(func(node: Node) -> bool: return node is HangingSword).pop_back()


func _find_flock() -> SwordFlock:
	return arena.get_children().filter(func(node: Node) -> bool: return node is SwordFlock and not node.is_queued_for_deletion()).pop_back()


func _count_flag(flag: int) -> int:
	var count: int = 0
	for index in horde.get_count():
		if horde.agents.body_flags[index] & flag:
			count += 1
	return count


func _count_hurt() -> int:
	var count: int = 0
	for index in horde.get_count():
		if horde.get_agent_health(index) < horde.agents.max_healths[index]:
			count += 1
	return count
