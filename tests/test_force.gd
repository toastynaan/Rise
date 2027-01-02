extends "res://tests/test_harness.gd"
## Tests the Force school: each ability at every tier and form, the class
## skills, the passives and every class step.
## Run with: tests/run_all.sh force
## or faster, in parts: tests/run_all.sh force:rules force:classes force:force_push
## and so on, with the id of each move for its tiers

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const ABILITIES: Array[StringName] = [&"force_push", &"gravity_pulse", &"force_crush", &"gravity_throw", &"debris_storm", &"gravity_area", &"zero_gravity", &"collision", &"horizontal_gravity"]
const BIG_ENEMY: PackedScene = preload("res://scenes/enemies/knight.tscn")


func _run_tests() -> void:
	for id in ABILITIES:
		if wants("tiers") or wants(id):
			await _test_tiers(id)
	if wants("rules"):
		await _test_ability_rules()
		await _test_debris()
		await _test_passives()
		await _test_bosses()
	if wants("classes"):
		await _test_kineticist()
		await _test_telekinetic()


## Every ability at every tier and both forms hurts something.
func _test_tiers(id: StringName) -> void:
	section("Every tier and form of %s" % id)
	var definition: AbilityDefinition = player.ability_pool.find(id)
	var top: int = AbilityTier.Tier.LEGENDARY
	if not definition.get_options(AbilityTier.Tier.MYTHIC, []).is_empty():
		top = AbilityTier.Tier.MYTHIC
	for tier in top + 1:
		for form in 2:
			if form == 1 and tier < AbilityTier.Tier.RARE:
				continue
			await _reset()
			_spawn_crowd()
			var before: float = player.damage_log.get_amount(id)
			var ability: Ability = TrainingBuild.set_ability(player, id, tier, form, 3)
			ability.set("_cooldown_left", 0.1)
			if id == &"debris_storm":
				await _run_and_turn()
			elif id == &"force_crush":
				await frames(330)
			else:
				await frames(110)
			var dealt: float = player.damage_log.get_amount(id) - before
			check("%s, tier %d, form %d" % [id, tier, form], dealt > 0.0, "%.0f damage" % dealt)


func _test_ability_rules() -> void:
	section("Ability rules")
	await _reset()
	for n in 6:
		spawn_tough(Vector3(0.0, 0.0, -1.5 - n * 1.0))
	give(&"force_push", 1)
	await frames(50)
	check("the target plows through those behind it", _count_flag(HordeBodies.Flag.DOWN | HordeBodies.Flag.FLYING) >= 3, "%d off their feet" % _count_flag(HordeBodies.Flag.DOWN | HordeBodies.Flag.FLYING))

	await _reset()
	await place(Vector3(-34.0, 0.0, 0.0))
	for n in 8:
		spawn_tough(Vector3(-38.0 - n * 0.4, 0.0, (n % 3 - 1) * 0.6))
	give(&"force_push", 4)
	player.loadout.get_abilities()[0].set("_bolts_fired", 4)
	await frames(80)
	check("a Bulldozer crushes a group at the wall", _get_worst_loss() >= 40.0, "%.0f damage to one" % _get_worst_loss())

	await _reset()
	for n in 20:
		spawn_tough(Vector3(0.0, 0.0, -7.0) + _around(n, 20, 1.0 + n % 3))
	give(&"force_crush", 4)
	await frames(260)
	var highest: float = 0.0
	for n in 20:
		await frames(6)
		for i in horde.get_count():
			highest = maxf(highest, horde.get_agent_position(i).y)
	check("Falling Sky hangs them above the room", highest > 3.5, "%.1f m up" % highest)

	await _reset()
	horde.spawn(1, Vector3(4.0, 0.0, 3.0))
	horde.agents.healths[0] = TOUGH
	horde.agents.max_healths[0] = TOUGH
	await frames(2)
	give(&"gravity_throw", 5)
	await frames(90)
	check("a Wrecking Ball swings an armored enemy", _count_flag(HordeBodies.Flag.HANGING) == 1)
	for n in 12:
		spawn_tough(OPEN_GROUND + _around(n, 12, 4.0))
	await frames(120)
	check("Twin Moons keep two in the air", get_tree().root.find_children("*", "WreckingBall", true, false).size() == 2)


func _test_debris() -> void:
	section("Debris Storm")
	await _reset()
	give(&"debris_storm", 3)
	var storm: DebrisStorm = player.loadout.get_abilities()[0]
	Input.action_press("move_forward")
	await frames(150)
	var circling: int = storm.get_stone_count()
	check("running gathers stones", circling >= 2, "%d stones" % circling)
	Input.action_release("move_forward")
	Input.action_press("move_right")
	await frames(12)
	check("a sharp turn flings them", storm.get_stone_count() < circling, "%d left" % storm.get_stone_count())
	await frames(150)
	release_all()
	var knight: BigEnemy = _add_boss(player.global_position + Vector3(10.0, 0.0, 0.0))
	await frames(2)
	var returned: bool = storm.try_return(knight, Vector3.LEFT, 30.0, 16.0)
	check("a stone sends an arrow back", returned and knight.health.get_ratio() < 1.0)
	knight.queue_free()


func _test_passives() -> void:
	section("Passives")
	for has_passive: bool in [false, true]:
		await _reset()
		if has_passive:
			player.traits.add(&"aftershock")
		await frames(2)
		var body: int = spawn_tough(Vector3(0.0, 0.0, -6.0))
		for n in 6:
			spawn_tough(Vector3(0.0, 0.0, -14.0) + _around(n, 6, 1.5))
		horde.set_physics_process(true)
		horde.bodies.force.lob(body, Vector3(0.0, 0.0, -14.0), 10.0, 0.1, &"test")
		await frames(50)
		var hurt: int = 0
		for i in horde.get_count():
			if horde.get_agent_health(i) < TOUGH:
				hurt += 1
		if has_passive:
			check("Aftershock hurts those around a landing", hurt >= 4, "%d hurt" % hurt)
		else:
			check("without it a body hurts what it touches", hurt <= 3, "%d hurt" % hurt)
	await _reset()
	player.traits.add(&"pile_up")
	await frames(2)
	for n in 6:
		spawn_tough(Vector3(0.0, 0.0, -10.0 - n * 0.8))
	horde.bodies.put_down(0)
	var most: int = 0
	for n in 12:
		await frames(6)
		most = maxi(most, _count_flag(HordeBodies.Flag.DOWN))
	check("Pile-Up trips those behind", most >= 2 and most <= 4, "%d down at once" % most)


func _test_kineticist() -> void:
	section("Kineticist")
	await _reset()
	player.traits.add(&"loaded_bodies")
	await frames(2)
	var body: int = spawn_tough(Vector3(-40.0, 0.0, 0.0))
	horde.status.apply(body, Status.Kind.CORRUPTED, 9.0, 0.0)
	horde.bodies.force.throw(body, Vector3(-15.0, 4.0, 0.0), 10.0, &"test")
	await frames(45)
	check("Loaded Bodies land three times as hard", TOUGH - horde.get_agent_health(0) >= 30.0, "lost %.0f" % (TOUGH - horde.get_agent_health(0)))

	await _reset()
	TrainingBuild.set_class(player, &"kineticist", 3)
	await frames(2)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.start_cooldown()
	var stones: Node = player.get_node("ForceTraits").get_child(0)
	var most: int = 0
	player.global_position.y = 3.0
	for n in 150:
		# Keep a body under the player, wherever they come down.
		if n % 20 == 0:
			spawn_tough(player.global_position * Vector3(1.0, 0.0, 1.0))
			horde.bodies.put_down(horde.get_count() - 1, 9.0)
		await physics_frame
		most = maxi(most, stones.call("get_bounces"))
	check("Stepping Stones bounces three times", most == 3, "%d bounces" % most)
	check("the third makes the class skill ready", skill.is_ready())

	await _reset()
	TrainingBuild.set_class(player, &"kineticist", 4)
	await frames(2)
	for n in 16:
		spawn_tough(OPEN_GROUND + _around(n, 16, 3.0))
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(75)
	var spread: float = get_mean_distance()
	await frames(65)
	check("Aftermath drags the thrown back", get_mean_distance() < spread * 0.7, "%.1f m to %.1f m" % [spread, get_mean_distance()])

	await _reset()
	TrainingBuild.set_class(player, &"kineticist", 5)
	await place(Vector3(0.0, 0.0, 14.0))
	Input.action_press("move_forward")
	await frames(195)
	var crowd: PlayerCrowdPush = player.get_node("CrowdPush")
	check("Unstoppable Force starts at full run", crowd.is_ignored)
	for n in 5:
		spawn_tough(player.global_position + Vector3(0.3 * (n - 2), 0.0, -3.0))
	await frames(30)
	check("it throws light enemies aside", _count_flag(HordeBodies.Flag.FLYING | HordeBodies.Flag.DOWN) >= 3)
	release_all()
	await frames(40)
	check("a stop ends it", not crowd.is_ignored)


func _test_telekinetic() -> void:
	section("Telekinetic")
	await _reset()
	TrainingBuild.set_class(player, &"telekinetic", 0)
	await frames(2)
	var center: Vector3 = SkillAim.get_ground_point(player, 18.0)
	for n in 12:
		spawn_tough(center + _around(n, 12, 2.0))
	await frames(2)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(45)
	check("Upheaval lifts them", _count_flag(HordeBodies.Flag.HANGING) >= 10, "%d in the air" % _count_flag(HordeBodies.Flag.HANGING))
	await frames(80)
	check("and they come down hurt", _get_worst_loss() > 0.0)

	await _reset()
	TrainingBuild.set_class(player, &"telekinetic", 2)
	await frames(2)
	for n in 8:
		spawn_tough(Vector3(12.0, 0.0, -6.0) + _around(n, 8, 1.0))
	var body: int = spawn_tough(Vector3(0.0, 0.0, -6.0))
	horde.bodies.force.thrown_count = 3
	horde.bodies.force.throw(body, Vector3(0.0, 9.0, 0.0), 5.0, &"test")
	await frames(90)
	check("Third Hand throws a body on", horde.bodies.force.thrown_count == 5 and horde.get_agent_position(8).x > 6.0)

	await _reset()
	TrainingBuild.set_class(player, &"telekinetic", 1)
	await frames(2)
	body = spawn_tough(Vector3(0.0, 0.0, -6.0))
	horde.status.apply(body, Status.Kind.CORRUPTED, 9.0, 0.0)
	horde.bodies.force.throw(body, Vector3(8.0, 6.0, 0.0), 5.0, &"test")
	await frames(40)
	check("Suspension hangs it first", horde.bodies.has(0, HordeBodies.Flag.HANGING) and absf(horde.get_agent_position(0).x) < 1.0)
	await frames(60)
	check("then throws it", horde.get_agent_position(0).x > 2.0)

	await _reset()
	TrainingBuild.set_class(player, &"telekinetic", 2)
	await frames(2)
	body = spawn_tough(Vector3(-41.0, 0.0, 0.0))
	horde.bodies.force.throw(body, Vector3(-16.0, 5.0, 0.0), 5.0, &"test")
	await frames(60)
	check("Backstop pins it to the wall", horde.bodies.force.get_pin_count() == 1 and horde.get_agent_position(0).y > 0.3)
	await frames(150)
	check("and lets go", horde.bodies.force.get_pin_count() == 0 and horde.get_agent_position(0).y < 0.2)

	await _reset()
	horde.spawn(1, Vector3(5.0, 0.0, 3.0))
	TrainingBuild.set_class(player, &"telekinetic", 3)
	await frames(60)
	check("Fourth Hand plucks a Brute up", _count_flag(HordeBodies.Flag.HANGING) == 1)

	await _reset()
	TrainingBuild.set_class(player, &"telekinetic", 4)
	await frames(2)
	center = SkillAim.get_ground_point(player, 18.0)
	horde.spawn(1, center)
	horde.agents.healths[0] = TOUGH
	await frames(2)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(125)
	check("the torn floor crushes a heavy enemy", TOUGH - horde.get_agent_health(0) >= 100.0, "lost %.0f" % (TOUGH - horde.get_agent_health(0)))

	await _reset()
	TrainingBuild.set_class(player, &"telekinetic", 5)
	await frames(2)
	for n in 30:
		spawn_tough(OPEN_GROUND + _around(n, 30, 4.0 + n % 5))
	var room: Node = player.get_node("ForceTraits").get_children().back()
	room.call("tip_now")
	await frames(65)
	var start: Vector3 = _get_middle()
	await frames(118)
	var way: Vector3 = SkillAim.get_flat_direction(player)
	check("Which Way Is Down drops the room", (_get_middle() - start).dot(way) > 8.0, "%.1f m" % (_get_middle() - start).dot(way))


## Bosses are hit by what lands on them and are never moved.
func _test_bosses() -> void:
	section("Bosses")
	await _reset()
	var knight: BigEnemy = _add_boss(Vector3(0.0, 0.0, -10.0))
	knight.get_node("AI").set_physics_process(false)
	var body: int = spawn_tough(Vector3(0.0, 0.0, -4.0))
	await frames(2)
	horde.bodies.force.lob(body, knight.global_position, 20.0, 2.0, &"test")
	await frames(60)
	check("a thrown body hurts a boss", knight.health.get_ratio() < 1.0)
	knight.queue_free()


func _reset() -> void:
	release_all()
	remove_abilities()
	TrainingBuild.clear_class(player)
	for passive: StringName in [&"aftershock", &"pile_up", &"momentum"]:
		player.traits.remove(passive)
	await clear_horde()
	await place(OPEN_GROUND)


func _around(n: int, total: int, radius: float) -> Vector3:
	var angle: float = TAU * n / total
	return Vector3(cos(angle), 0.0, sin(angle)) * radius


## Tough enemies near the player and in a group further off, with a Brute.
func _spawn_crowd() -> void:
	for n in 12:
		spawn_tough(OPEN_GROUND + _around(n, 12, 2.2))
	for n in 14:
		spawn_tough(Vector3(0.0, 0.0, -6.0) + _around(n, 14, 1.0 + n % 3))
	horde.spawn(1, Vector3(4.0, 0.0, -3.0))
	horde.agents.healths[horde.get_count() - 1] = TOUGH
	horde.agents.max_healths[horde.get_count() - 1] = TOUGH


func _run_and_turn() -> void:
	Input.action_press("move_forward")
	await frames(100)
	Input.action_release("move_forward")
	Input.action_press("move_right")
	await frames(60)
	release_all()


func _add_boss(position: Vector3) -> BigEnemy:
	var enemy: BigEnemy = BIG_ENEMY.instantiate()
	arena.add_child(enemy)
	enemy.global_position = position
	return enemy


func _count_flag(flags: int) -> int:
	var count: int = 0
	for i in horde.get_count():
		if horde.agents.body_flags[i] & flags:
			count += 1
	return count


func _get_worst_loss() -> float:
	var worst: float = 0.0
	for i in horde.get_count():
		worst = maxf(worst, horde.agents.max_healths[i] - horde.get_agent_health(i))
	return worst


func _get_middle() -> Vector3:
	var total: Vector3 = Vector3.ZERO
	for i in horde.get_count():
		total += horde.get_agent_position(i)
	return total / maxi(horde.get_count(), 1)
