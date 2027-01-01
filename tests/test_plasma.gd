extends "res://tests/test_harness.gd"
## Tests the Plasma Fusion (Fire + Lightning): the web of beams and its
## limits, the three transformations, Arc Furnace, Grounding Rod and the
## class line.
## Run with: tests/run_all.sh plasma

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const SPOT: Vector3 = Vector3(0.0, 0.0, -3.0)

var plasma: PlasmaRule:
	get:
		return PlasmaRule.find(player)


func _run_tests() -> void:
	await _test_web()
	await _test_limits()
	await _test_boss()
	await _test_hot_wire()
	await _test_tethered_sun()
	await _test_live_rail()
	await _test_arc_furnace()
	await _test_grounding_rod()
	await _test_class_line()


func _test_web() -> void:
	section("The web")
	await _reset()
	var left: int = _spawn_still(SPOT + Vector3(-4.0, 0.0, 0.0))
	var right: int = _spawn_still(SPOT + Vector3(4.0, 0.0, 0.0))
	var between: int = _spawn_still(SPOT)
	var beside: int = _spawn_still(SPOT + Vector3(0.0, 0.0, 3.0))
	horde.status.burn.ignite(left, 20.0, 0.0)
	horde.status.burn.ignite(right, 20.0, 0.0)
	await frames(30)
	check("Burning alone makes no beam", plasma.beams.is_empty())
	_light(left)
	_light(right)
	await frames(130)
	check("Burning and Shocked are joined", plasma.beams.size() == 1)
	check("who stands in the beam is cut, twice a second", plasma.cut_count >= 3 and plasma.cut_count <= 5 and _loss(between) > 0.0, "%d cuts" % plasma.cut_count)
	check("nobody else is", _loss(beside) == 0.0 and _loss(left) == 0.0)
	check("a cut discharges nobody", horde.status.shock.is_shocked(left))
	horde.status.burn.put_out(left)
	await frames(60)
	check("without the fire the beam goes out", plasma.beams.is_empty())
	player.traits.remove(&"plasma")
	await frames(3)
	check("without the Fusion the rule is gone", plasma == null)


func _test_limits() -> void:
	section("Limits")
	await _reset()
	for n in 36:
		_light(_spawn_still(SPOT + Vector3(n % 6 * 3.0 - 7.5, 0.0, -n / 6 * 3.0)))
	await frames(60)
	check("fifteen beams at most", plasma.beams.size() == PlasmaRule.MOST, "%d" % plasma.beams.size())
	for n in 20:
		plasma.join(plasma.find_hand, func() -> Vector3: return SPOT, 1.0)
	var webs: int = plasma.beams.filter(func(beam: PlasmaBeam) -> bool: return beam.kind == PlasmaBeam.Kind.WEB).size()
	check("the other pieces take the place of the web", plasma.beams.size() == PlasmaRule.MOST and webs == 0)


func _test_boss() -> void:
	section("Bosses")
	await _reset()
	var knight: BigEnemy = await _spawn_knight(SPOT)
	var far: int = _spawn_still(SPOT + Vector3(6.0, 0.0, 0.0))
	knight.status.put(Status.Kind.BURNING, 20.0, 0.0)
	knight.status.put(Status.Kind.SHOCKED, 20.0, 1.0)
	_light(far)
	await frames(30)
	check("a boss is an end like any other", plasma.beams.size() == 1)
	knight.status.clear(Status.Kind.SHOCKED)
	knight.status.clear(Status.Kind.BURNING)
	await frames(60)
	var before: float = knight.health.get_ratio()
	var beam: PlasmaBeam = plasma.join(func() -> Vector3: return SPOT + Vector3(-3.0, 1.0, 0.0), func() -> Vector3: return SPOT + Vector3(3.0, 1.0, 0.0), 1.0)
	await frames(20)
	check("and is cut by one", beam != null and knight.health.get_ratio() < before)
	knight.free()


func _test_hot_wire() -> void:
	section("Hot Wire")
	await _reset()
	for n in 6:
		_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -3.0 - n * 2.5))
	TrainingBuild.set_ability(player, &"chain_lightning", 3, 0, 0, true)
	check("the chain stays as beams", await _wait_for(func() -> bool: return plasma.beams.size() >= 3, 200), "%d" % plasma.beams.size())
	remove_abilities()


func _test_tethered_sun() -> void:
	section("Tethered Sun")
	await _reset()
	var ahead: Vector3 = Vector3.FORWARD
	var near: int = _spawn_still(OPEN_GROUND + ahead * 3.0)
	for n in 6:
		_spawn_still(OPEN_GROUND + ahead * 11.0 + Vector3(n - 2.5, 0.0, 0.0))
	TrainingBuild.set_ability(player, &"fireball", 3, 0, 0, true)
	check("a beam joins the fireball to the hand", await _wait_for(func() -> bool: return not plasma.beams.is_empty(), 200))
	for ability: Ability in player.loadout.get_abilities():
		ability.set_physics_process(false)
	check("it passes over the first enemy, which the beam cuts", await _wait_for(func() -> bool: return _loss(near) > 0.0 and plasma.cut_count > 0, 90))
	check("and ends when the fireball bursts", await _wait_for(func() -> bool: return get_tree().get_nodes_in_group(FireShot.GROUP).is_empty(), 180))
	await frames(5)
	check("with it the beam", plasma.beams.is_empty())


func _test_live_rail() -> void:
	section("Live Rail")
	await _reset()
	TrainingBuild.set_ability(player, &"cinder_trail", 3, 0, 0, true)
	Input.action_press("move_forward")
	await frames(45)
	Input.action_release("move_forward")
	Input.action_press("move_right")
	await frames(30)
	var beam: PlasmaBeam = plasma.beams[0] if not plasma.beams.is_empty() else null
	check("a beam joins the player to the end of the trail", beam != null and beam.from.distance_to(beam.to) > 3.0)
	Input.action_release("move_right")
	remove_abilities()
	await frames(40)
	check("without the trail it goes out", plasma.beams.is_empty())


func _test_arc_furnace() -> void:
	section("Arc Furnace")
	await _reset()
	var ring: Array[int] = []
	for n in 8:
		ring.append(_spawn_still(OPEN_GROUND + Vector3.FORWARD.rotated(Vector3.UP, n * TAU / 8.0) * 5.5))
	var inside: int = _spawn_still(OPEN_GROUND + Vector3(2.5, 0.0, 0.0))
	give(&"arc_furnace")
	check("what an orb touches is Burning and Shocked", await _wait_for(func() -> bool: return ring.any(func(index: int) -> bool: return plasma.is_ready(Foe.from_swarm(horde, index))), 900))
	check("the beam between them cuts who stands inside", await _wait_for(func() -> bool: return _loss(inside) > 0.0, 200))
	remove_abilities()
	check("it ends", await _wait_for(func() -> bool: return arena.find_children("*", "FurnaceOrbs", false, false).is_empty(), 500))


func _test_grounding_rod() -> void:
	section("Grounding Rod")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"grounding_rod"))
	var rod_place: Vector3 = await _plant_nowhere()
	for n in 6:
		_spawn_still(rod_place + Vector3.FORWARD.rotated(Vector3.UP, n) * (3.0 + n))
	await frames(2)
	_press()
	check("with no beams it lights the four nearest", plasma.beams.size() == 4 and plasma.beams.all(_is_spoke), "%d" % plasma.beams.size())
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"grounding_rod"))
	for n in 6:
		_light(_spawn_still(rod_place + Vector3.FORWARD.rotated(Vector3.UP, n * TAU / 6.0) * 5.0))
	await frames(40)
	var webs: int = plasma.beams.size()
	_press()
	check("every beam joins the rod", webs >= 4 and plasma.beams.size() >= webs and plasma.beams.all(_is_spoke), "%d beams" % webs)
	await frames(200)
	check("the spokes stay", plasma.beams.size() >= 4)
	await frames(200)
	check("until the rod goes out", not is_instance_valid(plasma.rod) and not plasma.beams.any(_is_spoke))


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _reset()
		TrainingBuild.set_class(player, &"plasma_mage", tier)
		if tier == 1:
			check("Plasma Mage carries Grounding Rod", player.classes.get_display_name() == "Plasma Mage" and player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"grounding_rod")
		var place: Vector3 = await _plant_nowhere()
		var light: int = _spawn_still(place + Vector3(6.0, 0.0, 0.0))
		var brute: int = _spawn_brute(place + Vector3(-6.0, 0.0, 0.0))
		var guest: int = _spawn_still(place + Vector3(3.0, 0.0, 0.0))
		await frames(2)
		_press()
		await frames(300)
		var before: float = _loss(guest)
		await _wait_for(func() -> bool: return not is_instance_valid(plasma.rod), 900)
		var distance: float = horde.agents.positions[light].distance_to(place)
		check("tier %d: a light enemy is %s" % [tier, "hauled in" if tier >= 3 else "left where it is"], (distance < 3.0) == (tier >= 3), "%.1f m" % distance)
		check("tier %d: a heavy one stays" % tier, horde.agents.positions[brute].distance_to(place) > 4.0)
		await frames(2)
		check("tier %d: the star bursts: %s" % [tier, tier == 5], (_loss(guest) - before > 25.0) == (tier == 5), "%.0f damage" % (_loss(guest) - before))
	check("it ends as The Captive Star", player.classes.get_display_name() == "The Captive Star")
	await _reset()


## Where a rod lands from here.
func _plant_nowhere() -> Vector3:
	await frames(2)
	return player.skills.get_skill(SkillSlots.Slot.PRIMARY)._find_place(horde.nav)


func _is_spoke(beam: PlasmaBeam) -> bool:
	return beam.kind == PlasmaBeam.Kind.SPOKE


func _light(index: int) -> void:
	horde.status.burn.ignite(index, 20.0, 0.0)
	horde.status.shock.shock(index, 20.0, 1.0)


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
	for left_over in arena.find_children("*", "PlasmaRod", false, false) + arena.find_children("*", "FurnaceOrbs", false, false):
		left_over.queue_free()
	TrainingBuild.unlock_fusion(player, &"plasma")
	player.traits.add(&"plasma")
	await frames(2)
	await clear_horde()
	await place(OPEN_GROUND)
	await frames(75)
	plasma.cut_count = 0
