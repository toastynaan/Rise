extends "res://tests/test_harness.gd"
## Tests for Grave Tide, the Fusion of Necromancy and Force: thrown
## summons, the three transformations, the new ability and the class.

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const W: ArmySim.Unit = ArmySim.Unit.WARRIOR


func _run_tests() -> void:
	player.souls.trickle_interval = 0.0
	await _reset()
	await _test_rule()
	await _test_well()
	await _test_break_ranks()
	await _test_bone_belt()
	await _test_siege_giant()
	await _test_arm()
	await _test_class()


func _test_rule() -> void:
	section("The rule")
	var team: Array[Summon] = await _raise(8, Vector3(0.0, 0.0, 1.5))
	_spawn_crowd(OPEN_GROUND + Vector3(0.0, 0.0, -10.0), 16)
	give(&"telekinetic_grasp", 0, 0, 1)
	await _until(func() -> bool: return army.throws.count_in_air() > 0, 120)
	silence_abilities()
	var thrown: Summon = null
	for summon in team:
		if summon.state == Summon.State.THROWN:
			thrown = summon
	check("Force throws a summon", thrown != null and army.get_count() == 8)
	if thrown == null:
		return
	army.hurt(thrown, 99999.0)
	check("nothing hurts it in the air", thrown.is_alive())
	await _until(func() -> bool: return thrown.state != Summon.State.THROWN, 80)
	check("it bursts and climbs out where it landed", thrown.state == Summon.State.RISING
		and thrown.position.distance_to(player.global_position) > 6.5, "%.1f m away" % thrown.position.distance_to(player.global_position))
	await frames(60)
	check("it fights there before it walks home", thrown.is_up() and thrown.position.distance_to(player.global_position) > 6.0)
	check("it cannot be thrown again at once", not army.throws.can_throw(thrown))
	var free: int = army.throws.pick(player.global_position, 30.0, 20).size()
	for summon in army.throws.pick(player.global_position, 30.0, 20):
		army.throws.throw_to(summon, OPEN_GROUND + Vector3(0.0, 0.0, -8.0), null, 0.0, SummonThrows.Landing.BURST)
	check("at most six are in the air", free == 6 and army.throws.count_in_air() == 6, "%d" % free)
	var giant: Summon = army.raise(ArmySim.Unit.COLOSSUS, OPEN_GROUND)
	await frames(100)
	check("a Colossus is not thrown", not army.throws.can_throw(giant))
	await _reset()


func _test_well() -> void:
	section("Wells")
	await _raise(4, Vector3(0.0, 0.0, 2.0))
	_spawn_crowd(OPEN_GROUND + Vector3(0.0, 0.0, -11.0), 14)
	give(&"gravity_well", 0, 0, 1)
	var nearest: float = INF
	for n in 30:
		await frames(5)
		for well in get_tree().get_nodes_in_group(WellField.GROUP):
			for summon in army.summons:
				nearest = minf(nearest, summon.position.distance_to((well as Node3D).global_position))
	check("the army charges into a well", nearest < 3.0, "%.1f m from its middle" % nearest)
	silence_abilities()
	await frames(60)
	SummonThrows.join(self, army.summons[0].position, 6.0, OPEN_GROUND + Vector3(8.0, 0.0, -4.0), 0.6)
	check("a sling takes the summons along", army.throws.count_in_air() > 0)
	await _reset()


func _test_break_ranks() -> void:
	section("Break Ranks")
	for form in 2:
		await _raise(6, Vector3(0.0, 0.0, 1.0))
		_spawn_crowd(OPEN_GROUND, 14)
		var ability: Ability = _transform(&"kinetic_explosion", form)
		check("form %d carries it" % form, ability.is_on("ranks"))
		var most: int = 0
		var grips: int = 0
		var furthest: float = 0.0
		for n in 45:
			await frames(2)
			most = maxi(most, army.throws.count_in_air())
			var now: int = 0
			for summon in army.summons:
				now += summon.grips.size()
				if summon.is_up():
					furthest = maxf(furthest, summon.position.distance_to(player.global_position))
			if most > 0 and army.throws.count_in_air() == 0:
				grips = maxi(grips, now)
		check("the blast throws the warriors out", most == 6 and furthest > 4.5, "%d thrown, %.1f m" % [most, furthest])
		check("they hold what comes down beside them", grips >= 3, "%d held" % grips)
		await _reset()


func _test_bone_belt() -> void:
	section("Bone Belt")
	give(&"raise_dead", 0, 0, 1)
	await frames(90)
	var storm: DebrisStorm = _transform(&"debris_storm", 0) as DebrisStorm
	player.loadout.get_abilities()[0].set_physics_process(false)
	for has_souls: bool in [true, false]:
		if army.get_count() > 0:
			army.hurt(army.summons[0], 99999.0)
			await frames(2)
		army.graves.clear()
		player.souls.current = 3 if has_souls else 0
		await place(OPEN_GROUND)
		army.graves.add(OPEN_GROUND + Vector3(0.0, 0.0, -4.0), W)
		Input.action_press("move_forward")
		await frames(60)
		check("the bones join the circle", army.graves.count() == 0 and _count_bones(storm) == 1, "%d" % _count_bones(storm))
		Input.action_release("move_forward")
		Input.action_press("move_right")
		await frames(100)
		release_all()
		if has_souls:
			check("the summon stands up where they land", army.count_of(W) == 1 and player.souls.current == 0)
		else:
			check("with no Souls the bones only hit", army.count_of(W) == 0 and _count_bones(storm) == 0)
	await _reset()


func _test_siege_giant() -> void:
	section("Siege Giant")
	_transform(&"bone_colossus", 0)
	await frames(150)
	var giant: Summon = army.summons[0]
	horde.spawn(1, giant.position + Vector3(0.0, 0.0, -9.0))
	var brute: int = horde.agents.serials[horde.get_count() - 1]
	horde.agents.healths[horde.agents.find(brute)] = TOUGH
	horde.agents.max_healths[horde.agents.find(brute)] = TOUGH
	for n in 5:
		spawn_tough(giant.position + Vector3(n * 0.5 - 1.0, 0.0, -1.6))
	var was_carried: bool = false
	for n in 60:
		await frames(4)
		for index in horde.get_count():
			was_carried = was_carried or horde.agents.positions[index].y > 2.5
	check("it lifts an enemy over its head", was_carried)
	check("and throws it at the toughest one", horde.get_agent_health(horde.agents.find(brute)) < TOUGH)
	await clear_horde()
	await _raise(2, giant.position - OPEN_GROUND + Vector3(0.0, 0.0, 1.5))
	var threw: bool = await _until(func() -> bool: return army.throws.count_in_air() > 0, 240)
	check("with no enemy near it throws a warrior", threw)
	await _reset()


func _test_arm() -> void:
	section("Arm of the Buried Giant")
	for rank in [1, 0]:
		_spawn_crowd(OPEN_GROUND + Vector3(0.0, 0.0, -8.0), 24)
		horde.spawn(1, OPEN_GROUND + Vector3(5.0, 0.0, -9.0))
		var brute: int = horde.agents.serials[horde.get_count() - 1]
		horde.agents.healths[horde.get_count() - 1] = TOUGH
		TrainingBuild.set_ability(player, &"arm_of_the_buried_giant", 0, 0, rank)
		var most: int = 0
		for n in 95:
			await frames(2)
			var lifted: int = 0
			for index in horde.get_count():
				if horde.agents.positions[index].y > 2.0:
					lifted += 1
			most = maxi(most, lifted)
		check("it lifts a fistful", most >= 5 and most <= 15, "%d" % most)
		check("and slams it on the toughest", horde.get_agent_health(horde.agents.find(brute)) < TOUGH - 40.0)
		await _until(func() -> bool: return _count_arms() == 0, 200)
		check("then it sinks", _count_arms() == 0)
		await _reset()
	var boss: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	boss.position = OPEN_GROUND + Vector3(0.0, 0.0, -7.0)
	arena.add_child(boss)
	give(&"arm_of_the_buried_giant")
	await frames(200)
	check("it hits a boss that stands alone", boss.health.get_current_health() < boss.health.max_health)
	boss.free()
	await _reset()


func _test_class() -> void:
	section("Grave Warlord")
	# Look further ahead, so the throw goes some way.
	var rig: CameraRig = player.get_node("CameraPivot")
	rig.set_look_angles(0.0, deg_to_rad(-12.0))
	TrainingBuild.set_class(player, &"grave_warlord", 1)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	check("the class brings Hurl the Host and keeps the movement skill", skill.definition.id == &"hurl_the_host"
		and player.skills.get_skill(SkillSlots.Slot.MOVEMENT) != null)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(30)
	check("with no army five of the dead fly", army.throws.count_in_air() == 5 and army.get_count() == 5)
	await frames(130)
	check("and get up where they land", _count_far(4.0) == 5, "%d" % _count_far(4.0))
	await _reset()

	TrainingBuild.set_class(player, &"grave_warlord", 4)
	skill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	await _raise(12, Vector3(0.0, 0.0, 1.0))
	var giant: Summon = army.raise(ArmySim.Unit.COLOSSUS, OPEN_GROUND + Vector3(3.0, 0.0, 2.0))
	await frames(60)
	for n in 4:
		army.graves.add(OPEN_GROUND + Vector3(n * 2.0 - 3.0, 0.0, 6.0), W)
	var point: Vector3 = SkillAim.get_ground_point(player, 22.0)
	for index in _spawn_crowd(point, 12):
		horde.bodies.hold(index, 5.0)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	check("it recovers sooner at Legendary", skill.get_cooldown_ratio() < 0.65)
	await frames(30)
	check("the whole army turns in the air", army.throws.count_in_air() == 13, "%d" % army.throws.count_in_air())
	check("Bone Rain empties the graves", army.graves.count() == 0)
	await frames(75)
	check("the Colossus lands last", giant.state == Summon.State.THROWN and army.throws.count_in_air() == 1)
	await frames(60)
	check("all get up there", _count_far(4.0) == 13 and army.throws.count_in_air() == 0, "%d" % _count_far(4.0))
	check("the graves open again around them", army.graves.count() == 4)
	check("the impact hurts the crowd", player.damage_log.get_amount(&"hurl_the_host") > 100.0)
	await _reset()

	TrainingBuild.set_class(player, &"grave_warlord", 5)
	await _raise(10, Vector3(0.0, 0.0, 1.0))
	point = SkillAim.get_ground_point(player, 22.0)
	var far: float = point.distance_to(player.global_position)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(100)
	_spawn_crowd(point.lerp(player.global_position, 0.3), 14)
	var most_carried: int = 0
	var rolled: bool = false
	for n in 60:
		await frames(4)
		var carried: int = 0
		for index in horde.get_count():
			if horde.agents.throw_marks[index] & ForceThrows.Mark.CARRIED:
				carried += 1
		most_carried = maxi(most_carried, carried)
		rolled = rolled or (carried > 0 and army.throws.count_in_air() == 10)
	check("the army rolls back as a wave", rolled, "from %.1f m" % far)
	check("and carries the crowd along", most_carried >= 6, "%d" % most_carried)
	await frames(60)
	check("nobody is lost", army.get_count() == 10 and army.throws.count_in_air() == 0)
	await _reset()


# --- Helpers ----------------------------------------------------------------

## Raises warriors in a row and waits until they stand.
func _raise(amount: int, offset: Vector3) -> Array[Summon]:
	var team: Array[Summon] = []
	for n in amount:
		var summon: Summon = army.raise(W, OPEN_GROUND + offset + Vector3((n - amount * 0.5) * 0.7, 0.0, 0.0))
		summon.max_health = TOUGH
		summon.health = TOUGH
		team.append(summon)
	await frames(50)
	return team


func _spawn_crowd(center: Vector3, amount: int) -> Array[int]:
	var result: Array[int] = []
	for n in amount:
		var angle: float = n * 2.4
		result.append(spawn_tough(center + Vector3(cos(angle), 0.0, sin(angle)) * (0.8 + sqrt(n) * 0.45)))
	return result


## Gives an ability at Epic with its Grave Tide transformation.
func _transform(id: StringName, form: int) -> Ability:
	return TrainingBuild.set_ability(player, id, 3, form, 0, true)


## Waits until `is_done` returns true, at most `ticks`.
func _until(is_done: Callable, ticks: int) -> bool:
	for n in ticks:
		if is_done.call():
			return true
		await frames(1)
	return is_done.call()


func _count_bones(storm: DebrisStorm) -> int:
	var total: int = 0
	for stone: DebrisStorm.Stone in storm.get("_stones"):
		if stone.grave != null:
			total += 1
	return total


func _count_arms() -> int:
	var total: int = 0
	for child in arena.get_children():
		if child is GiantArm:
			total += 1
	return total


## Summons further than this from the player.
func _count_far(distance: float) -> int:
	var total: int = 0
	for summon in army.summons:
		if summon.position.distance_to(player.global_position) > distance:
			total += 1
	return total


## An empty arena, no army, and a player who holds only the Fusion.
func _reset() -> void:
	release_all()
	remove_abilities()
	TrainingBuild.clear_class(player)
	await frames(2)
	await clear_horde()
	while army.get_count() > 0:
		army.dismiss(army.summons[0])
	army.graves.clear()
	player.souls.current = 0
	player.traits.add(&"grave_tide")
	if not player.fusions.has(&"grave_tide"):
		TrainingBuild.unlock_fusion(player, &"grave_tide")
	await place(OPEN_GROUND)
