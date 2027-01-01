extends "res://tests/test_harness.gd"
## Tests the Kinetic Inferno Fusion (Fire + Force): fire with weight, the
## three transformations, Comet, Firelift and the class line.
## Run with: tests/run_all.sh kinetic_inferno

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const BRUTE: int = 1
const BURNING: int = Status.Kind.BURNING

var patches: FirePatches


func _run_tests() -> void:
	patches = FirePatches.find(self)
	await _test_wells()
	await _test_throws()
	await _test_furnace_heart()
	await _test_burning_hail()
	await _test_orbiting_suns()
	await _test_comet()
	await _test_firelift()
	await _test_class_line()


func _test_wells() -> void:
	section("Wells pull fire")
	await _reset()
	check("the Fusion turns the rule on", horde.bodies.force.fire != null)
	var well: WellField = WellField.new()
	well.radius = 3.5
	well.pull_speed = 4.0
	well.duration = 3.0
	arena.add_child(well)
	well.global_position = Vector3(0.0, 0.0, -6.0)
	var patch: FirePatch = _light(Vector3(4.5, 0.0, -6.0), 1.0)
	var carried: FirePatch = _light(Vector3(-4.5, 0.0, -6.0), 1.0)
	carried.is_carried = true
	var shot: FireShot = FireShot.new()
	shot.speed = 6.0
	shot.max_distance = 30.0
	arena.add_child(shot)
	shot.launch(Vector3(5.0, 1.0, -3.0), Vector3.LEFT, _make_hit(5.0))
	await frames(40)
	var bent: Vector3 = shot.get("_direction") if is_instance_valid(shot) else Vector3.ZERO
	await frames(60)
	check("burning floor slides to the well", patch.position.distance_to(well.global_position) < 2.6, "%.1f m" % patch.position.distance_to(well.global_position))
	check("the fire around the player does not", is_equal_approx(carried.position.x, -4.5))
	check("a fireball bends to it", bent.z < -0.3, "%.2f" % bent.z)
	well.free()


func _test_throws() -> void:
	section("Throws take fire along")
	await _reset()
	var rule: KineticInfernoRule = horde.bodies.force.fire
	var body: int = _spawn_still(Vector3(0.0, 0.0, -3.0))
	var patch: FirePatch = _light(Vector3(0.0, 0.0, -3.0), 1.0)
	horde.bodies.force.lob(body, Vector3(7.0, 0.0, -3.0), 1.0, 1.0, &"test", 0.7)
	await frames(3)
	check("a body thrown off fire burns", horde.status.has(body, BURNING))
	await _until(func() -> bool: return patch.position.x > 5.0, 60)
	check("the flames go with it", patch.position.x > 5.0, "%.1f" % patch.position.x)
	await _reset()
	body = _spawn_still(Vector3(0.0, 0.0, -3.0))
	horde.bodies.force.lob(body, Vector3(7.0, 0.0, -3.0), 1.0, 1.0, &"test", 0.7)
	await frames(80)
	check("a body that does not burn lights nothing", rule.lit_count == 0)
	horde.status.apply(body, BURNING, 9.0, 1.0)
	horde.bodies.force.lob(body, Vector3(0.0, 0.0, -3.0), 1.0, 1.0, &"test", 0.7)
	await _until(func() -> bool: return rule.lit_count > 0, 90)
	check("a Burning one sets fire to where it lands", rule.lit_count == 1 and patches.find_near(Vector3(0.0, 0.0, -3.0), 1.0).size() == 1)
	var weak: int = horde.get_count()
	horde.spawn(0, Vector3(0.0, 0.0, -8.0))
	horde.status.apply(weak, BURNING, 9.0, 1.0)
	var blow: HitInfo = _make_hit(9999.0)
	blow.force = 14.0
	blow.lift = 0.6
	blow.throws = true
	horde.damage_agent(weak, blow, Vector3.RIGHT)
	await _until(func() -> bool: return rule.lit_count > 1, 120)
	check("so does one that died in the air", rule.lit_count == 2, "%d" % rule.lit_count)


func _test_furnace_heart() -> void:
	section("Furnace Heart")
	await _reset()
	var cold: float = await _run_furnace(0)
	await _reset()
	var hot: float = await _run_furnace(8)
	check("a well without fire still bursts", cold > 0.0, "%.0f" % cold)
	check("it swallows the fire around it", _swallowed >= 6, "%d" % _swallowed)
	check("and closes harder for it", hot > cold * 1.8, "%.0f against %.0f" % [hot, cold])


var _swallowed: int = 0


func _run_furnace(fires: int) -> float:
	for n in 6:
		_spawn_still(Vector3(cos(n) * 1.5, 0.0, -6.0 + sin(n) * 1.5))
	for n in fires:
		_light(Vector3(cos(n * 0.8) * 4.5, 0.0, -6.0 + sin(n * 0.8) * 4.5), 0.8)
	_take(&"gravity_well", 3)
	_swallowed = 0
	var heart: FurnaceHeart
	var blast: HitInfo = _make_hit(0.0)
	for n in 420:
		await physics_frame
		if heart == null:
			var found: Array[Node] = arena.find_children("*", "FurnaceHeart", true, false)
			if not found.is_empty():
				heart = found[0]
				blast = heart.hit
				silence_abilities()
		elif is_instance_valid(heart) and not heart.is_queued_for_deletion():
			_swallowed = heart.swallowed
		else:
			break
	await frames(3)
	info("%.0f of %.0f damage came from the heart" % [blast.damage, TOUGH - horde.agents.healths[0]])
	return blast.damage


func _test_burning_hail() -> void:
	section("Burning Hail")
	await _reset()
	for n in 14:
		_spawn_still(Vector3(cos(n * 0.45) * 5.0, 0.0, sin(n * 0.45) * 5.0 + 3.0))
	_take(&"telekinetic_grasp", 3)
	var rule: KineticInfernoRule = horde.bodies.force.fire
	await _until(func() -> bool: return rule.lit_count >= 2, 420)
	check("bodies burn before they are thrown", _count_burning() >= 2, "%d" % _count_burning())
	check("and light the floor where they fall", rule.lit_count >= 2, "%d fires" % rule.lit_count)


func _test_orbiting_suns() -> void:
	section("Orbiting Suns")
	await _reset()
	_take(&"fireball", 3)
	var ball: Ability = player.loadout.get_abilities()[0]
	for n in 5:
		ball.set("_cooldown_left", 0.0)
		await frames(3)
	var ring: OrbitingSuns = player.find_children("*", "OrbitingSuns", true, false)[0]
	check("fireballs gather around the player with nobody near", ring.get_count() >= 5, "%d" % ring.get_count())
	var near: int = _spawn_still(player.global_position + Vector3(2.7, 0.0, 0.0))
	await _until(func() -> bool: return horde.agents.healths[near] < TOUGH, 240)
	check("they burn whom they touch", horde.agents.healths[near] < TOUGH and horde.status.has(near, BURNING))
	for n in 8:
		_spawn_still(Vector3(cos(n) * 1.2, 0.0, -6.0 + sin(n) * 1.2))
	var most: int = 0
	for n in 300:
		ball.set("_cooldown_left", minf(ball.get("_cooldown_left"), 0.1))
		await physics_frame
		most = maxi(most, get_tree().get_nodes_in_group(FireShot.GROUP).size())
		if most >= 6:
			break
	silence_abilities()
	check("a full ring launches together", most >= 6, "%d" % most)
	await _until(func() -> bool: return horde.agents.healths[3] < TOUGH, 90)
	check("at the thickest group", horde.agents.healths[3] < TOUGH)


func _test_comet() -> void:
	section("Comet")
	await _reset()
	for n in 60:
		_spawn_still(Vector3((n % 5) * 0.8 - 1.6, 0.0, -3.0 - floorf(n / 5.0) * 0.9))
	horde.spawn(BRUTE, Vector3(0.0, 0.0, -9.0))
	var brute: int = horde.get_count() - 1
	horde.agents.healths[brute] = TOUGH
	horde.agents.speeds[brute] = 0.0
	await frames(2)
	var comet: RollingComet = _roll(Vector3(0.0, 0.0, -3.0), Vector3.FORWARD, 40)
	var first: int = comet.get_body_count()
	var first_size: float = comet.get_size()
	var most: int = 0
	var biggest: float = 0.0
	var brute_marks: int = 0
	var worst: float = 0.0
	for n in 420:
		await physics_frame
		if not is_instance_valid(comet) or comet.is_queued_for_deletion():
			break
		worst = maxf(worst, _worst_gap(comet) if n > 45 else 0.0)
		most = maxi(most, comet.get_body_count())
		biggest = maxf(biggest, comet.get_size())
		brute_marks |= horde.agents.throw_marks[brute] & ForceThrows.Mark.CARRIED
	check("it starts from a group", first >= 5, "%d" % first)
	check("it picks up more and grows", most > first + 10 and biggest > first_size + 0.5, "%d bodies, %.1f m" % [most, biggest])
	check("never more than forty", most <= 40)
	check("the bodies stay in the ball", worst < 1.6, "%.1f m off at worst" % worst)
	check("a heavy enemy is hit, not picked up", brute_marks == 0 and horde.agents.healths[brute] < TOUGH)
	check("it bursts in the end", not is_instance_valid(comet) or comet.is_queued_for_deletion())
	await frames(4)
	check("and lets everyone go", _count(func(i: int) -> bool: return horde.agents.throw_marks[i] & ForceThrows.Mark.CARRIED != 0) == 0)
	check("fire marks its way", patches.count() >= 4, "%d" % patches.count())

	await _reset()
	var knight: BigEnemy = _add_knight(Vector3(0.0, 0.0, -6.0))
	knight.get_node("AI").set_physics_process(false)
	comet = _roll(Vector3(0.0, 0.0, -1.0), Vector3.FORWARD, 40)
	await _until(func() -> bool: return knight.health.get_ratio() < 1.0, 240)
	check("a boss is hit", knight.health.get_ratio() < 1.0)
	knight.free()
	if is_instance_valid(comet):
		comet.free()

	await _reset()
	for n in 8:
		_spawn_still(Vector3(cos(n), 0.0, -4.0 + sin(n)))
	give(&"comet", 0, 0, 0)
	await _until(func() -> bool: return not arena.find_children("*", "RollingComet", true, false).is_empty(), 120)
	silence_abilities()
	check("the ability starts one by itself", not arena.find_children("*", "RollingComet", true, false).is_empty())


func _test_firelift() -> void:
	section("Firelift")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"firelift"))
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var old: Array[FirePatch] = []
	for n in 5:
		old.append(_light(OPEN_GROUND + way * (1.0 + n * 1.2), 1.1))
	for n in 40:
		_spawn_still(OPEN_GROUND + way * (1.0 + (n % 10) * 0.55) + way.cross(Vector3.UP) * (floorf(n / 10.0) * 0.4 - 0.6))
	horde.spawn(BRUTE, OPEN_GROUND + way * 3.0)
	var brute: int = horde.get_count() - 1
	horde.agents.healths[brute] = TOUGH
	await frames(2)
	_press()
	await frames(3)
	var carpet: FireCarpet = arena.find_children("*", "FireCarpet", true, false)[0]
	check("it rips up the burning floor", carpet.get_sheet_count() == 5 and not old[2].is_burning(), "%d" % carpet.get_sheet_count())
	check("with at most 25 enemies on it", carpet.get_body_count() == 25, "%d" % carpet.get_body_count())
	check("the heavy one is hit and stays", horde.agents.healths[brute] < TOUGH and horde.agents.throw_marks[brute] == 0)
	var target: Vector3 = Vector3.INF
	for n in 110:
		await physics_frame
		if is_instance_valid(carpet):
			target = carpet.get("_target")
	check("it lands where the player aims", target.distance_to(SkillAim.get_ground_point(player, 22.0)) < 1.0, "%.1f m off" % target.distance_to(SkillAim.get_ground_point(player, 22.0)))
	check("still burning", patches.find_near(target, 4.0).size() >= 5, "%d fires" % patches.find_near(target, 4.0).size())
	await _reset()
	_press()
	await frames(3)
	var lifted: Array[Node] = arena.find_children("*", "FireCarpet", true, false)
	check("with no fire near it tears up a patch of its own", lifted.size() == 1 and (lifted[0] as FireCarpet).get_sheet_count() == 1)
	await frames(100)


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"kinetic_pyre", 3)
	check("the class carries Firelift", player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"firelift")
	check("Comet Lord at Epic", player.classes.get_display_name() == "Comet Lord", player.classes.get_display_name())
	check("Rolling Fire: one Comet rolls on", await _count_comets() == 1)
	await _reset()
	TrainingBuild.set_class(player, &"kinetic_pyre", 5)
	check("it ends as World Annihilator", player.classes.get_display_name() == "World Annihilator")
	check("which finds fire far away and sends three", await _count_comets() == 3 and _far_fire_taken)
	await _reset()


var _far_fire_taken: bool = false


func _count_comets() -> int:
	var far: FirePatch = _light(OPEN_GROUND + Vector3(0.0, 0.0, -14.0), 1.0)
	await frames(2)
	_press()
	await frames(4)
	_far_fire_taken = not far.is_burning()
	var most: int = 0
	for n in 130:
		await physics_frame
		most = maxi(most, arena.find_children("*", "RollingComet", true, false).size())
	return most


func _press() -> void:
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()


func _roll(place: Vector3, way: Vector3, most: int) -> RollingComet:
	var comet: RollingComet = RollingComet.new()
	comet.direction = way
	comet.capacity = most
	comet.roll_hit = _make_hit(5.0)
	comet.burst_hit = _make_hit(10.0)
	comet.burst_hit.force = 12.0
	comet.ground_hit = _make_hit(1.0)
	comet.roll(player, place)
	return comet


## How far the body that is furthest out lies from the ball's surface.
func _worst_gap(comet: RollingComet) -> float:
	var worst: float = 0.0
	for serial: int in comet.get("_bodies"):
		var index: int = horde.agents.find(serial)
		if index != -1:
			var middle: Vector3 = horde.agents.positions[index] + Vector3.UP * 0.9
			worst = maxf(worst, middle.distance_to(comet.global_position) - comet.get_size())
	return worst


func _light(place: Vector3, radius: float) -> FirePatch:
	return FirePatches.light(player, place, radius, 9.0, _make_hit(0.0))


func _make_hit(damage: float) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.damage = damage
	hit.school = Schools.School.FIRE
	hit.source = &"test_fire"
	return hit


func _take(id: StringName, tier: int) -> void:
	TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _until(is_done: Callable, most_frames: int) -> void:
	for n in most_frames:
		if is_done.call():
			return
		await physics_frame


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _add_knight(at: Vector3) -> BigEnemy:
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	knight.position = at
	arena.add_child(knight)
	return knight


func _count_burning() -> int:
	return _count(func(index: int) -> bool: return horde.status.has(index, BURNING))


func _count(test: Callable) -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(test.call(index))
	return count


## An empty arena, and a player with nothing but the Fusion.
func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"kinetic_inferno")
	for kind: String in ["WellField", "RollingComet", "FireCarpet", "FireShot"]:
		for node in arena.find_children("*", kind, true, false):
			node.free()
	await clear_horde()
	for patch in patches.all:
		patch.die_down()
	await place(OPEN_GROUND)
	await frames(40)
	horde.bodies.force.fire.lit_count = 0
