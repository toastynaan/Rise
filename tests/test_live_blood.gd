extends "res://tests/test_harness.gd"
## Tests the Live Blood Fusion (Blood + Lightning): strikes that spilled
## blood carries and their limits, the three transformations, Heartstopper,
## Bloodstream and the class line.
## Run with: tests/run_all.sh live_blood

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const BRUTE: int = 1

var shock: ShockRules
var blood: SpilledBlood


func _run_tests() -> void:
	shock = ShockRules.find(self)
	blood = SpilledBlood.of(arena)
	await _test_rule()
	await _test_red_conductor()
	await _test_copper_lance()
	await _test_twitching_pool()
	await _test_heartstopper()
	await _test_bloodstream()
	await _test_class_line()


func _test_rule() -> void:
	section("Blood carries lightning")
	await _reset()
	var first: Foe = _wet_foe(Vector3(0.0, 0.0, -6.0))
	var second: Foe = _wet_foe(Vector3(6.0, 0.0, -6.0))
	var third: Foe = _wet_foe(Vector3(12.0, 0.0, -6.0))
	var dry: Foe = _foe(_spawn_still(Vector3(2.0, 0.0, -8.5)))
	_hit(first)
	await frames(3)
	check("another one in blood is struck and Shocked", _is_hurt(second) and shock.is_foe_shocked(second))
	check("one on dry floor is not", not _is_hurt(dry))
	check("what blood carried is not carried again", not _is_hurt(third))
	_hit(dry)
	await frames(3)
	check("nor is a strike on dry floor", not _is_hurt(third))
	await _reset()
	var line: Array[Foe] = []
	for n in 20:
		line.append(_wet_foe(Vector3(n % 5 * 1.4 - 3.0, 0.0, -5.0 - n / 5 * 1.4)))
	_hit(line[0])
	await frames(3)
	var hurt: int = _count_hurt(line)
	check("at most twelve", hurt == 13, "%d with the first" % hurt)
	await _reset()
	var foe: Foe = _wet_foe(Vector3(0.0, 0.0, -6.0))
	var knight: BigEnemy = _add_knight(Vector3(4.0, 0.0, -6.0))
	blood.spill(knight.global_position, 1.0)
	_hit(foe)
	await frames(3)
	check("a boss in blood is struck too", knight.health.get_ratio() < 1.0)
	knight.free()


func _test_red_conductor() -> void:
	section("Red Conductor")
	await _reset()
	var line: Array[Foe] = []
	for n in 3:
		line.append(_wet_foe(OPEN_GROUND + Vector3(0.0, 0.0, -3.0 - n * 7.0)))
	for n in 24:
		blood.spill(OPEN_GROUND + Vector3(0.0, 0.0, -2.0 - n * 0.7), 0.0)
	_take(&"chain_lightning", 3)
	await _until(func() -> bool: return _is_hurt(line[0]), 200)
	remove_abilities()
	await frames(10)
	check("a chain runs along blood, however far", _count_hurt(line) == 3, "%d of 3" % _count_hurt(line))


func _test_copper_lance() -> void:
	section("Copper Lance")
	await _reset()
	var mark: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -5.0)))
	_take(&"blood_lance", 3)
	await _until(func() -> bool: return _find("CopperRod") != null, 250)
	remove_abilities()
	await frames(5)
	var rod: CopperRod = _find("CopperRod")
	check("the lance stands where it stops", rod != null)
	var beside: Foe = _foe(_spawn_still(rod.global_position + Vector3(1.0, 0.0, 0.5)))
	mark = _foe(_spawn_still(rod.global_position.lerp(rod._from, 0.5)))
	await frames(2)
	var share: float = mark.get_health_share()
	var place: Vector3 = LightningRods.next(self, rod.global_position + Vector3(0.0, 0.0, 5.0))
	check("it draws the next strike", place.distance_to(rod.global_position) < 0.1)
	check("which runs down the line behind it", mark.get_health_share() < share and beside.is_alive())
	check("it draws nothing from far away", not Targeting.found(LightningRods.next(self, rod.global_position + Vector3(0.0, 0.0, 12.0))))
	await _until(func() -> bool: return _find("CopperRod") == null, 400)
	check("it falls after four seconds", _find("CopperRod") == null)


func _test_twitching_pool() -> void:
	section("Twitching Pool")
	await _reset()
	for n in 12:
		_spawn_still(OPEN_GROUND + Vector3(cos(n * TAU / 12.0) * 1.7, 0.0, sin(n * TAU / 12.0) * 1.7 - 6.0))
	_take(&"crimson_pool", 3)
	await _until(func() -> bool: return _find("CrimsonPoolZone") != null, 200)
	remove_abilities()
	var zone: CrimsonPoolZone = _find("CrimsonPoolZone")
	await frames(5)
	check("the pool is spilled blood", blood.is_wet(zone.global_position))
	var inside: PackedInt32Array = horde.query_circle(zone.global_position, zone.radius)
	var gap: float = _get_mean_gap(inside, zone.global_position)
	_hit(_foe(inside[0]))
	await frames(12)
	check("a strike jerks everyone toward the middle", _get_mean_gap(inside, zone.global_position) < gap - 0.2, "%.2f to %.2f" % [gap, _get_mean_gap(inside, zone.global_position)])
	zone.queue_free()


func _test_heartstopper() -> void:
	section("Heartstopper")
	await _reset()
	var foe: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -5.0)))
	var near: Foe = _foe(_spawn_still(OPEN_GROUND + Vector3(1.2, 0.0, -5.0)))
	horde.agents.healths[foe.get_index()] = TOUGH * 2.0
	horde.agents.max_healths[foe.get_index()] = TOUGH * 2.0
	_take(&"heartstopper", 0)
	await _until(func() -> bool: return _find("StoppedHeart") != null, 200)
	remove_abilities()
	await frames(3)
	check("the toughest one is held", horde.bodies.has(foe.get_index(), HordeBodies.Flag.HELD))
	await _until(func() -> bool: return _find("StoppedHeart") == null, 200)
	check("its wounds burst", horde.wounds.get_count(foe.get_index()) < 3 and _is_hurt(foe))
	check("and shock those around", shock.is_foe_shocked(near) and blood.is_wet(foe.get_position()))
	await _reset()
	_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -5.0))
	_take(&"heartstopper", 0)
	await _until(func() -> bool: return _find("StoppedHeart") != null, 200)
	await _until(func() -> bool: return _find("StoppedHeart") == null, 200)
	await _until(func() -> bool: return _find("StoppedHeart") != null, 900)
	check("it is cast again after the first heart is gone", _find("StoppedHeart") != null)
	remove_abilities()
	await _until(func() -> bool: return _find("StoppedHeart") == null, 200)
	await _reset()
	var knight: BigEnemy = _add_knight(OPEN_GROUND + Vector3(0.0, 0.0, -6.0))
	knight.health.take_damage(knight.health.get_current_health() - 1.0)
	_take(&"heartstopper", 0)
	await _until(func() -> bool: return _find("StoppedHeart") != null, 200)
	remove_abilities()
	await frames(5)
	check("a boss is slowed by half", is_equal_approx(knight.status.get_speed_scale(), 0.5))
	await _until(func() -> bool: return _find("StoppedHeart") == null, 200)
	check("and the burst cannot kill it", knight.is_alive())
	knight.free()


func _test_bloodstream() -> void:
	section("Bloodstream")
	await _reset()
	TrainingBuild.set_class(player, &"storm_sanguinist", 1)
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var side: Vector3 = way.cross(Vector3.UP)
	# A bend: straight on, then to the side and on.
	for n in 12:
		blood.spill(OPEN_GROUND + way * n * 0.6, 0.4)
	for n in 12:
		blood.spill(OPEN_GROUND + way * (6.6 + n * 0.6) + side * minf(n * 0.5, 3.0), 0.4)
	var end: Vector3 = OPEN_GROUND + way * 13.2 + side * 3.0
	var on_it: Foe = _foe(_spawn_still(OPEN_GROUND + way * 4.0))
	var at_end: Foe = _foe(_spawn_still(OPEN_GROUND + way * 12.0 + side * 3.0))
	await _press()
	await frames(6)
	check("nothing can hurt the player on the way", player.skills.ignores_crowd())
	await _until(func() -> bool: return not player.skills.ignores_crowd(), 120)
	check("the player follows the blood round a bend", player.global_position.distance_to(end) < 1.6, str(player.global_position - end))
	await frames(20)
	check("and stops there", player.global_position.distance_to(end) < 2.5, "%.1f m on" % player.global_position.distance_to(end))
	check("and strikes who stands in it", _is_hurt(on_it) and _is_hurt(at_end))
	await _reset()
	await _press()
	await _until(func() -> bool: return not player.skills.ignores_crowd(), 120)
	var leap: float = player.global_position.distance_to(OPEN_GROUND)
	check("with no blood it is a short leap", leap > 5.0 and leap < 7.5, "%.1f m" % leap)


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"storm_sanguinist", 5)
	var way: Vector3 = SkillAim.get_flat_direction(player)
	for n in 16:
		blood.spill(OPEN_GROUND + way * n * 0.6, 0.5)
	var on_it: Foe = _foe(_spawn_still(OPEN_GROUND + way * 3.0))
	var standing: Foe = _wet_foe(OPEN_GROUND + way * 11.0 + way.cross(Vector3.UP) * 4.0)
	blood.spill(standing.get_position(), 1.4)
	await _press()
	await _until(func() -> bool: return not player.skills.ignores_crowd(), 120)
	await frames(8)
	check("Mythic: lightning throws up those who stand in blood", standing.get_position().y > 0.4 and _is_hurt(standing))
	check("Epic: the way stays live", _find("LiveWire") != null)
	await frames(40)
	var share: float = on_it.get_health_share()
	await _until(func() -> bool: return on_it.get_health_share() < share, 100)
	check("and strikes who stands in it", on_it.get_health_share() < share)
	TrainingBuild.clear_class(player)


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"live_blood")
	await clear_horde()
	blood.drink(OPEN_GROUND, 100.0)
	await frames(65)
	place(OPEN_GROUND)
	await frames(6)


func _take(id: StringName, tier: int) -> void:
	TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _press() -> void:
	await frames(3)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()


func _hit(foe: Foe) -> void:
	var hit: HitInfo = HitInfo.new()
	hit.damage = 10.0
	hit.school = Schools.School.LIGHTNING
	foe.strike(hit, Vector3.ZERO)


func _foe(index: int) -> Foe:
	return Foe.from_swarm(horde, index)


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


## Someone who stands in a small puddle.
func _wet_foe(at: Vector3) -> Foe:
	blood.spill(at, 0.4)
	return _foe(_spawn_still(at))


func _is_hurt(foe: Foe) -> bool:
	return foe.get_health_share() < 1.0


func _count_hurt(foes: Array[Foe]) -> int:
	return foes.filter(_is_hurt).size()


func _get_mean_gap(indices: PackedInt32Array, center: Vector3) -> float:
	var total: float = 0.0
	for index in indices:
		total += horde.agents.positions[index].distance_to(center)
	return total / maxf(indices.size(), 1.0)
