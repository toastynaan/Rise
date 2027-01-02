extends "res://tests/test_harness.gd"
## Tests the Storm Edge Fusion (Lightning + Blade): cuts that travel along
## arcs, the three transformations, Returning Thunder, Follow the Blade and
## the class line.
## Run with: tests/run_all.sh storm_edge

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const SPOT: Vector3 = Vector3(0.0, 0.0, -3.0)

var shock: ShockRules:
	get:
		return horde.status.shock


func _run_tests() -> void:
	await _test_repeats()
	await _test_limit()
	await _test_open_side()
	await _test_swordfall()
	await _test_verdict()
	await _test_queue()
	await _test_returning_thunder()
	await _test_follow_the_blade()
	await _test_class_line()


func _test_repeats() -> void:
	section("A cut travels along the arc")
	for kind: HitInfo.Kind in [HitInfo.Kind.BLUNT, HitInfo.Kind.CUT]:
		await _reset()
		var first: int = _spawn_still(SPOT)
		var second: int = _spawn_still(SPOT + Vector3(2.0, 0.0, 0.0))
		var third: int = _spawn_still(SPOT + Vector3(5.0, 0.0, 0.0))
		shock.shock(first, 5.0, 4.0)
		horde.damage_agent(first, _make_hit(kind, 50.0), Vector3.FORWARD)
		await frames(6)
		if kind == HitInfo.Kind.BLUNT:
			check("a blow sends only the arc", absf(_loss(second) - 4.0) < 0.1, "%.0f damage" % _loss(second))
			continue
		check("a cut goes along at 60%", absf(_loss(second) - 34.0) < 0.1, "%.0f damage" % _loss(second))
		check("and not a second time", _loss(third) == 0.0 and shock.edge.repeat_count == 1)
		check("whom it reaches is Shocked", shock.is_shocked(second))
	var deadly: HitInfo = _make_hit(HitInfo.Kind.CUT, 20.0)
	deadly.execute_below = 0.5
	deadly.takes_arm = true
	var copy: HitInfo = shock.edge.copy_cut(deadly)
	check("it takes arms but never executes", copy.takes_arm and copy.execute_below == 0.0 and copy.is_secondary)
	player.traits.remove(&"storm_edge")
	await frames(3)
	check("without the Fusion the rule is gone", shock.edge == null)


func _test_limit() -> void:
	section("Twenty a second")
	await _reset()
	for n in 40:
		shock.shock(_spawn_still(SPOT + Vector3(n % 10 * 0.8 - 4.0, 0.0, -n / 10 * 0.8)), 5.0, 1.0)
	await frames(2)
	Hits.circle(self, SPOT, 9.0, _make_hit(HitInfo.Kind.CUT, 5.0))
	await frames(10)
	check("twenty repeated cuts at most", shock.edge.repeat_count == 20, "%d" % shock.edge.repeat_count)


func _test_open_side() -> void:
	section("The open side")
	await _reset()
	var knight: BigEnemy = await _spawn_knight(SPOT + Vector3(2.0, 0.0, 0.0))
	var missed: int = 0
	for side in ArmorSides.SIDE_COUNT:
		knight.openings = 1 << side
		var way: Vector3 = shock.edge._find_open_side(Foe.from_boss(knight), Vector3.RIGHT)
		missed += int(not ArmorSides.is_open(knight.openings, way, knight.get_yaw()))
	check("a repeated cut finds it on a boss, whichever it is", missed == 0)
	var first: int = _spawn_still(SPOT)
	shock.shock(first, 5.0, 4.0)
	var before: float = knight.health.get_ratio()
	horde.damage_agent(first, _make_hit(HitInfo.Kind.CUT, 50.0), Vector3.FORWARD)
	await frames(6)
	check("and the boss is cut", knight.health.get_ratio() < before and shock.edge.repeat_count == 1)
	knight.free()


func _test_swordfall() -> void:
	section("Swordfall")
	await _reset()
	var victim: int = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -5.0))
	TrainingBuild.set_ability(player, &"lightning_strike", 3, 0, 0, true)
	var swords: StandingSwords = StandingSwords.of(player)
	check("a bolt leaves a sword standing", await _wait_for(func() -> bool: return swords.count_standing() > 0, 240) and _loss(victim) > 0.0)
	remove_abilities()
	for n in 12:
		swords.drop(OPEN_GROUND + Vector3(n - 6.0, 0.0, 6.0), _make_hit(HitInfo.Kind.CUT, 9.0), 4.0)
	check("eight at most", swords.count_standing() == StandingSwords.MOST)
	await frames(270)
	check("they are gone after four seconds", swords.count_standing() == 0)

	await _reset()
	swords.flown_count = 0
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var chaser: int = _spawn_still(OPEN_GROUND - ahead * 5.0)
	swords.drop(OPEN_GROUND + ahead * 2.0, _make_hit(HitInfo.Kind.CUT, 9.0), 4.0)
	await frames(30)
	check("a sword waits while the player stands", swords.flown_count == 0)
	Input.action_press("move_forward")
	var is_hit: bool = await _wait_for(func() -> bool: return _loss(chaser) > 0.0, 120)
	Input.action_release("move_forward")
	check("run past it and it flies at the one behind", is_hit and swords.flown_count == 1, "%.0f damage" % _loss(chaser))


func _test_verdict() -> void:
	section("Thunder Verdict")
	await _reset()
	var victim: int = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
	TrainingBuild.set_ability(player, &"cleave", 3, 0, 0, true)
	var blades: DrivenBlades = shock.edge.blades
	check("the blade stays in its target", await _wait_for(func() -> bool: return blades.count() == 1, 240))
	player.loadout.get_abilities()[0].set_physics_process(false)
	var before: float = _loss(victim)
	horde.damage_agent(victim, _make_bolt(), Vector3.FORWARD)
	await frames(12)
	check("lightning drives it in", blades.drive_count == 1 and _loss(victim) > before + 10.0, "%.0f damage" % (_loss(victim) - before))
	for n in 6:
		horde.damage_agent(victim, _make_bolt(), Vector3.FORWARD)
	await frames(50)
	check("four times at most", blades.drive_count == 4 and blades.count() == 0, "%d" % blades.drive_count)
	await _reset()
	var knight: BigEnemy = await _spawn_knight(SPOT)
	blades = shock.edge.blades
	blades.stab(Foe.from_boss(knight), Vector3.FORWARD, _make_hit(HitInfo.Kind.CUT, 20.0), 2.0)
	knight.take_hit(_make_bolt(), Vector3.FORWARD)
	await frames(10)
	check("a boss's blade is driven in too", blades.drive_count >= 1)
	await frames(130)
	check("after two seconds it is gone", blades.count() == 0)
	knight.free()


func _test_queue() -> void:
	section("Dead Queue")
	await _reset()
	var cross: CrossCut = CrossCut.new()
	cross.hang_time = 4.0
	cross.queue = 5
	cross.make_cut = _make_hit.bind(HitInfo.Kind.CUT, 10.0)
	arena.add_child(cross)
	cross.start(SPOT, Vector3.FORWARD)
	await frames(10)
	var beside: int = _spawn_still(SPOT + Vector3(2.4, 0.0, 0.0))
	var row: Array[int] = []
	for n in range(1, 8):
		row.append(_spawn_still(SPOT + Vector3(0.0, 0.0, -1.5 * n)))
	await frames(20)
	check("nobody in the crossing, nobody is cut", row.all(func(index: int) -> bool: return _loss(index) == 0.0))
	horde.agents.positions[row[0]] = SPOT
	await frames(30)
	var cut: int = row.filter(func(index: int) -> bool: return _loss(index) > 0.0).size()
	check("the first to step in is cut, with those behind it", cut == 5 and _loss(row[6]) == 0.0, "%d cut" % cut)
	check("not the one beside the line", _loss(beside) == 0.0)
	await frames(30)
	check("then the trap is spent", not is_instance_valid(cross))


func _test_returning_thunder() -> void:
	section("Returning Thunder")
	await _reset()
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var line: Array[int] = []
	for n in 6:
		line.append(_spawn_still(OPEN_GROUND + ahead * (3.0 + n * 2.4)))
	var stray: int = _spawn_still(OPEN_GROUND - ahead * 5.0)
	give(&"returning_thunder")
	check("it cuts its way back through every body", await _wait_for(func() -> bool: return line.all(func(index: int) -> bool: return _loss(index) > 0.0), 700))
	check("and shocks them", line.all(shock.is_shocked))
	check("nobody beyond the player is touched", _loss(stray) == 0.0)
	check("it ends at the player", await _wait_for(func() -> bool: return arena.find_children("*", "ReturningBlade", false, false).is_empty(), 200))


func _test_follow_the_blade() -> void:
	section("Follow the Blade")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"follow_the_blade"))
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var side: Vector3 = ahead.cross(Vector3.UP)
	var brute: int = _spawn_brute(OPEN_GROUND + ahead * 9.0)
	var near: int = _spawn_still(OPEN_GROUND + ahead * 9.0 + side * 3.0)
	var far: int = _spawn_still(OPEN_GROUND + ahead * 9.0 + side * 8.0)
	_press()
	check("the sword sticks in the first tough enemy and shocks around it", await _wait_for(func() -> bool: return shock.is_shocked(brute) and shock.is_shocked(near), 60))
	check("the player is still here", player.global_position.distance_to(OPEN_GROUND) < 1.0 and not shock.is_shocked(far))
	var before: float = health.get_ratio()
	check("half a second later they arrive and cut", await _wait_for(func() -> bool: return _loss(brute) > 20.0 and _loss(near) > 20.0, 80), "%.0f damage" % _loss(near))
	health.invulnerable = false
	health.take_damage(20.0)
	health.invulnerable = true
	check("nothing hurts them on arrival", health.get_ratio() == before and player.global_position.distance_to(OPEN_GROUND) > 6.0)
	var there: Vector3 = player.global_position
	await frames(30)
	check("they come to rest near by", player.global_position.distance_to(there) < 2.5, "%.1f m" % player.global_position.distance_to(there))
	check("they are visible again", (player.get_node("VisualRoot") as Node3D).visible)


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _reset()
		TrainingBuild.set_class(player, &"thunder_executioner", tier)
		if tier == 1:
			check("Thunder Executioner carries Follow the Blade", player.classes.get_display_name() == "Thunder Executioner" and player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"follow_the_blade")
		var ahead: Vector3 = SkillAim.get_flat_direction(player)
		var side: Vector3 = ahead.cross(Vector3.UP)
		var marks: Array[int] = []
		for offset: Vector3 in [ahead * 7.0, ahead * 7.0 + side * 9.0, ahead * 14.0 + side * 9.0]:
			marks.append(_spawn_brute(OPEN_GROUND + offset))
		StandingSwords.of(player)._swords.clear()
		_press()
		await frames(170)
		var cut: int = marks.filter(func(index: int) -> bool: return _loss(index) > 40.0).size()
		check("tier %d: it goes to %d" % [tier, 3 if tier == 5 else 1], cut == (3 if tier == 5 else 1), "%d" % cut)
		check("tier %d: swords stand around the arrival: %s" % [tier, tier >= 3], (StandingSwords.of(player).count_standing() >= 5) == (tier >= 3), "%d" % StandingSwords.of(player).count_standing())
	check("it ends as The Edge of the Storm", player.classes.get_display_name() == "The Edge of the Storm")
	await _reset()


func _make_hit(kind: HitInfo.Kind, damage: float) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.kind = kind
	hit.damage = damage
	return hit


func _make_bolt() -> HitInfo:
	var hit: HitInfo = _make_hit(HitInfo.Kind.BLUNT, 1.0)
	hit.school = Schools.School.LIGHTNING
	hit.status = Status.Kind.SHOCKED
	hit.status_time = 2.0
	hit.status_power = 1.0
	return hit


func _press() -> void:
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).make_ready()
	player.skills.press(SkillSlots.Slot.PRIMARY)


func _wait_for(is_done: Callable, most: int) -> bool:
	for n in most:
		if is_done.call():
			return true
		await physics_frame
	return is_done.call()


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _spawn_brute(at: Vector3) -> int:
	horde.spawn(1, at)
	var index: int = horde.get_count() - 1
	horde.agents.healths[index] = TOUGH
	horde.agents.max_healths[index] = TOUGH
	horde.agents.speeds[index] = 0.0
	return index


func _spawn_knight(at: Vector3) -> BigEnemy:
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	knight.position = at
	arena.add_child(knight)
	knight.get_node("AI").set_physics_process(false)
	await frames(2)
	return knight


func _loss(index: int) -> float:
	return TOUGH - horde.agents.healths[index]


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"storm_edge")
	player.traits.add(&"storm_edge")
	await frames(2)
	await clear_horde()
	await place(OPEN_GROUND)
	# Long enough for the limit of repeated cuts to run out.
	await frames(75)
	shock.edge.repeat_count = 0
	shock.edge.blades.drive_count = 0
