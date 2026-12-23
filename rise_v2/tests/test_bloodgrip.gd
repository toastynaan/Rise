extends "res://tests/test_harness.gd"
## Tests the Bloodgrip Fusion (Blood + Force): the yank, the three
## transformations, Marionette, Curtain Call and the class line.
## Run with: tests/run_all.sh bloodgrip

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const BRUTE: int = 1


func _run_tests() -> void:
	await _test_yank()
	await _test_yank_into_boss()
	await _test_red_strings()
	await _test_beating_heart()
	await _test_implode()
	await _test_marionette()
	await _test_curtain_call()
	await _test_class_line()


func _test_yank() -> void:
	section("The yank")
	await _reset()
	var rule: BloodgripRule = horde.wounds.grip
	check("the Fusion turns the rule on", rule != null)
	var first: int = _spawn_still(Vector3(-3.0, 0.0, -5.0), 2)
	var second: int = _spawn_still(Vector3(3.0, 0.0, -5.0), 3)
	_push(first)
	await _until(func() -> bool: return rule.joined_count >= 1, 60)
	check("a Force hit yanks one into the other", _gap(first, second) < 1.6, "%.1f m" % _gap(first, second))
	check("both carry the wounds of both", _wounds(first) == 5 and _wounds(second) == 5, "%d and %d" % [_wounds(first), _wounds(second)])
	check("both are hurt and down", _is_hurt(first) and _is_hurt(second) and horde.bodies.has(second, HordeBodies.Flag.DOWN))
	_push(first)
	await frames(50)
	check("not again within two seconds", rule.joined_count == 1)
	await _until(func() -> bool:
		_push(first)
		return rule.joined_count >= 2, 120)
	await frames(3)
	check("ten together burst", rule.joined_count >= 2 and _wounds(first) == 0, "%d" % _wounds(first))
	await _reset()
	var alone: int = _spawn_still(Vector3(-3.0, 0.0, -5.0), 2)
	_spawn_still(Vector3(3.0, 0.0, -5.0), 0)
	_push(alone)
	await frames(40)
	check("nothing happens without a second Bleeding one", horde.wounds.grip.joined_count == rule.joined_count and _wounds(alone) == 2)
	await _reset()
	for n in 120:
		_spawn_still(Vector3(n % 12 - 6.0, 0.0, -4.0 - floorf(n / 12.0)), 1)
	var before: int = horde.wounds.grip.joined_count
	var worst: float = 0.0
	for index in horde.get_count():
		_push(index)
	for n in 60:
		var started: int = Time.get_ticks_usec()
		horde.wounds.grip._step(1.0 / 60.0)
		worst = maxf(worst, (Time.get_ticks_usec() - started) / 1000.0)
		await physics_frame
	check("a hit on a whole crowd yanks many, cheaply", horde.wounds.grip.joined_count - before > 25 and worst < 6.0, "%d, %.1f ms at worst" % [horde.wounds.grip.joined_count - before, worst])


func _test_yank_into_boss() -> void:
	section("Bosses")
	await _reset()
	var knight: BigEnemy = _add_knight(OPEN_GROUND + Vector3(0.0, 0.0, -8.0))
	horde.wounds.open_boss(knight, 4, 1.0)
	_spawn_still(Vector3(6.0, 0.0, -8.0), 3)
	var joined: int = horde.wounds.grip.joined_count
	knight.take_hit(_make_push(), Vector3.FORWARD)
	await _until(func() -> bool: return horde.wounds.grip.joined_count > joined, 60)
	check("a light enemy is yanked into it", knight.status.wounds == 7, "%d wounds" % knight.status.wounds)
	check("and the boss is hurt", knight.health.get_ratio() < 1.0)
	knight.free()


func _test_red_strings() -> void:
	section("Red Strings")
	await _reset()
	for n in 6:
		_spawn_still(Vector3(-2.5 + n, 0.0, -3.0), 1)
	for n in 24:
		_spawn_still(Vector3(cos(n * 0.262) * 6.0, 0.0, sin(n * 0.262) * 6.0), 0)
	_take(&"telekinetic_grasp", 3)
	var whips: Array[StringWhip] = []
	var hits: int = 0
	var strung: int = 0
	for n in 150:
		await physics_frame
		for node in arena.get_children():
			if node is StringWhip:
				hits = maxi(hits, (node as StringWhip).hit_count)
				strung = maxi(strung, (node as StringWhip).bodies.size())
				if n < 100:
					player.loadout.get_abilities()[0].set_physics_process(false)
	check("a string of Bleeding enemies is whipped around", strung == 6, "%d" % strung)
	check("and hits the crowd", hits >= 6, "%d hit" % hits)
	check("which then Bleeds", _count_wounded() > 10, "%d" % _count_wounded())


func _test_beating_heart() -> void:
	section("Beating Heart")
	await _reset()
	for n in 6:
		_spawn_still(Vector3(cos(n) * 1.5, 0.0, -7.0 + sin(n) * 1.5), 0)
	_take(&"gravity_well", 3)
	var most: int = 0
	for n in 170:
		await physics_frame
		for index in horde.get_count():
			most = maxi(most, _wounds(index))
	check("each beat opens a wound", most >= 3, "%d wounds" % most)
	check("in everything it holds", _count_wounded() == 6, "%d" % _count_wounded())


func _test_implode() -> void:
	section("Implode")
	await _reset()
	var target: int = _spawn_still(Vector3(0.0, 0.0, -4.0), 4)
	for n in 8:
		_spawn_still(Vector3(cos(n * 0.785) * 3.6, 0.0, -4.0 + sin(n * 0.785) * 3.6), 0)
	_take(&"hemorrhage", 3)
	var closest: float = INF
	for n in 330:
		await physics_frame
		var total: float = 0.0
		for index in range(1, 9):
			total += _gap(index, target)
		closest = minf(closest, total / 8.0)
		if closest < 1.6 and _wounds(target) < 4:
			break
	check("the neighbors are dragged in", closest < 1.9, "%.1f m from it" % closest)
	await frames(5)
	check("and crushed", _count_hurt() == 9, "%d hurt" % _count_hurt())


func _test_marionette() -> void:
	section("Marionette")
	await _reset()
	horde.spawn(BRUTE, Vector3(3.0, 0.0, -4.0))
	horde.agents.healths[0] = TOUGH
	horde.agents.max_healths[0] = TOUGH
	var serial: int = horde.agents.serials[0]
	for n in 10:
		_spawn_still(Vector3(-3.0 + n * 0.7, 0.0, -7.0), 0)
	give(&"marionette", 0, 0, 0)
	await _until(func() -> bool: return Puppet.is_puppet(serial), 60)
	silence_abilities()
	check("it seizes the heavy enemy", Puppet.is_puppet(serial))
	await frames(200)
	check("which beats the others", _count_wounded() >= 4, "%d wounded" % _count_wounded())
	check("and cannot touch the player", horde.agents.attack_scales[horde.agents.find(serial)] == 0.0)
	await _until(func() -> bool: return not Puppet.is_puppet(serial), 200)
	await frames(30)
	var index: int = horde.agents.find(serial)
	check("then it is dropped, wounded", not Puppet.is_puppet(serial) and _wounds(index) >= 3 and horde.agents.throw_marks[index] == 0)
	check("and nothing is left in the way", horde.blockers.list.is_empty())


func _test_curtain_call() -> void:
	section("Curtain Call")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"curtain_call"))
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var side: Vector3 = way.cross(Vector3.UP)
	for n in 6:
		_spawn_still(OPEN_GROUND + way * (6.0 + n) - side * 4.0, 2)
		_spawn_still(OPEN_GROUND + way * (6.0 + n) + side * 4.0, 3)
	var bystander: int = _spawn_still(OPEN_GROUND + way * 8.0 + side * 2.5, 0)
	var highest: float = await _call()
	check("they are lifted", highest > 2.0, "%.1f m" % highest)
	var spread: float = 0.0
	var joined: int = 0
	for index in 12:
		spread += absf((horde.get_agent_position(index) - OPEN_GROUND).dot(side)) / 12.0
		joined += int(_wounds(index) >= 5)
	check("and clapped together on the line", spread < 1.6, "%.1f m from it" % spread)
	check("each pair adds its wounds together", joined == 12, "%d of 12" % joined)
	check("what does not Bleed is left alone", horde.agents.positions[bystander].distance_to(OPEN_GROUND + way * 8.0 + side * 2.5) < 1.5)

	await _reset()
	var weak: Array[int] = []
	for n in 6:
		weak.append(_spawn_still(OPEN_GROUND + way * 6.0 + side * (n * 1.5 - 3.75), 0))
	await _call()
	check("with nothing Bleeding it wounds the nearest first", _count_wounded() == 6, "%d" % _count_wounded())

	await _reset()
	var knight: BigEnemy = _add_knight(OPEN_GROUND + way * 9.0)
	knight.get_node("AI").set_physics_process(false)
	horde.wounds.open_boss(knight, 2, 1.0)
	for n in 4:
		_spawn_still(OPEN_GROUND + way * (7.0 + n) + side * 3.0, 1)
	var stood: Vector3 = knight.global_position
	await _call()
	check("bodies are swung into a boss, which stays", knight.status.wounds >= 6 and knight.health.get_ratio() < 1.0 and knight.global_position.distance_to(stood) < 0.5, "%d wounds" % knight.status.wounds)
	knight.free()


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"blood_puppeteer", 5)
	check("the class carries Curtain Call", player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"curtain_call")
	check("it ends as Tyrant of Flesh", player.classes.get_display_name() == "Tyrant of Flesh")
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var side: Vector3 = way.cross(Vector3.UP)
	for n in 4:
		horde.spawn(BRUTE, OPEN_GROUND + way * 10.0 + side * (n * 2.0 - 3.0))
		horde.agents.healths[n] = TOUGH
	for n in 4:
		_spawn_still(OPEN_GROUND + way * (5.0 + n) + side * (3.0 if n % 2 == 0 else -3.0), 1)
	await frames(2)
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).make_ready()
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).press()
	var claps: int = 0
	var puppets: int = 0
	for n in 160:
		await physics_frame
		var now: int = 0
		for node in arena.get_children():
			if node is Curtain:
				claps = maxi(claps, (node as Curtain).clap_count + int((node as Curtain).encores == 0 and (node as Curtain).get("_time") > 0.6))
			now += int(node is Puppet)
		puppets = maxi(puppets, now)
	check("Encore claps a second time", claps == 2, "%d" % claps)
	check("Tyrant of Flesh takes three puppets", puppets == 3, "%d" % puppets)
	await _reset()


## Uses the skill and waits until it is over. Returns how high a body rose.
func _call() -> float:
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	await frames(2)
	skill.make_ready()
	skill.press()
	var highest: float = 0.0
	for n in 50:
		await physics_frame
		for index in horde.get_count():
			highest = maxf(highest, horde.agents.positions[index].y)
	return highest


func _take(id: StringName, tier: int) -> void:
	TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _until(is_done: Callable, most_frames: int) -> void:
	for n in most_frames:
		if is_done.call():
			return
		await physics_frame


func _spawn_still(at: Vector3, wounds: int) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	horde.wounds.open(index, wounds, 1.0)
	return index


func _add_knight(at: Vector3) -> BigEnemy:
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	knight.position = at
	arena.add_child(knight)
	return knight


func _make_push() -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.school = Schools.School.FORCE
	hit.damage = 1.0
	return hit


func _push(index: int) -> void:
	horde.damage_agent(index, _make_push(), Vector3.FORWARD)


func _wounds(index: int) -> int:
	return horde.agents.wounds[index]


func _gap(first: int, second: int) -> float:
	return horde.get_agent_position(first).distance_to(horde.get_agent_position(second))


func _is_hurt(index: int) -> bool:
	return horde.agents.healths[index] < TOUGH


func _count_wounded() -> int:
	return _count(func(index: int) -> bool: return _wounds(index) > 0)


func _count_hurt() -> int:
	return _count(_is_hurt)


func _count(test: Callable) -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(test.call(index))
	return count


## An empty arena, and a player with nothing but the Fusion.
func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"bloodgrip")
	for well in get_tree().get_nodes_in_group(WellField.GROUP):
		well.free()
	await clear_horde()
	await place(OPEN_GROUND)
	await frames(60)
