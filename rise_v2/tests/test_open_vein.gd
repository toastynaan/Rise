extends "res://tests/void_harness.gd"
## Tests the Open Vein Fusion (Blood + Void): the way through a wound and
## its limits, the three transformations, Heart of the Abyss, Exit Wound and
## the class line.
## Run with: tests/run_all.sh open_vein

const NEAR: Vector3 = Vector3(0.0, 0.0, -1.0)
const FAR: Vector3 = Vector3(0.0, 0.0, -13.0)
const OWN: Array[String] = ["AbyssHeart", "WoundThrow", "WorldWound", "Leech"]

var vein: OpenVeinRule


func _run_tests() -> void:
	await _test_rule()
	await _test_bosses()
	await _test_runner()
	await _test_red_cell()
	await _test_burrowers()
	await _test_heart()
	await _test_exit_wound()
	await _test_class_line()


func _test_rule() -> void:
	section("Every wound is a door")
	await _start()
	var near: Foe = _wounded(NEAR, 5)
	var middle: Foe = _wounded(Vector3(0.0, 0.0, -7.0), 5)
	var far: Foe = _wounded(FAR, 5)
	var beside: Foe = _wounded(FAR + Vector3(1.0, 0.0, 0.0), 0)
	await frames(2)
	var hit: HitInfo = _make_hit(20.0, Schools.School.VOID)
	near.strike(hit, Vector3.FORWARD)
	await frames(3)
	check("a hit comes out of the furthest one", _is_hurt(far) and not _is_hurt(middle))
	check("and strikes those beside it", _is_hurt(beside))
	check("what comes out goes into no other wound", vein.exit_count == 1)
	near.strike(hit, Vector3.FORWARD)
	await frames(3)
	check("one attack does it once", vein.exit_count == 1)
	near.strike(_make_hit(20.0, Schools.School.BLADE), Vector3.FORWARD)
	await frames(3)
	check("another school does not", vein.exit_count == 1)
	middle.strike(_make_hit(20.0, Schools.School.BLOOD), Vector3.FORWARD)
	await frames(3)
	check("a Blood attack does", vein.exit_count == 2)
	await _start()
	near = _wounded(NEAR, 4)
	_wounded(FAR, 5)
	await frames(2)
	near.strike(_make_hit(20.0, Schools.School.VOID), Vector3.FORWARD)
	await frames(3)
	check("four wounds are not enough", vein.exit_count == 0)
	await _start()
	near = _wounded(NEAR, 6)
	hit = _make_hit(20.0, Schools.School.VOID)
	near.strike(hit, Vector3.FORWARD)
	await frames(3)
	check("with no way out the attack may try again", not hit.passed_wound)
	_wounded(FAR, 6)
	await frames(2)
	for n in 30:
		near.strike(_make_hit(1.0, Schools.School.VOID), Vector3.FORWARD)
		await frames(1)
	check("at most eight a second", vein.exit_count == OpenVeinRule.EXITS_PER_SECOND, "%d" % vein.exit_count)


func _test_bosses() -> void:
	section("Bosses")
	await _start()
	var knight: BigEnemy = _add_boss(FAR)
	knight.get_node("AI").set_physics_process(false)
	horde.wounds.open_boss(knight, 6, 1.0)
	var near: Foe = _wounded(NEAR, 6)
	await frames(2)
	near.strike(_make_hit(20.0, Schools.School.VOID), Vector3.FORWARD)
	await frames(3)
	check("a hit comes out of a boss", knight.health.get_ratio() < 1.0)
	var share: float = near.get_health_share()
	knight.take_hit(_make_hit(20.0, Schools.School.VOID), Vector3.FORWARD)
	await frames(3)
	check("and goes in through one", near.get_health_share() < share)
	knight.free()


func _test_runner() -> void:
	section("Vein Runner")
	await _start()
	var line: Array[Foe] = []
	for place: Vector3 in [Vector3(0.0, 0.0, -2.5), Vector3(0.0, 0.0, -13.0), Vector3(3.0, 0.0, -9.0), Vector3(-9.0, 0.0, 1.0), Vector3(-7.0, 0.0, -8.0)]:
		line.append(_wounded(place, 2))
	_use_fusion(&"void_orb")
	await _wait_for(func() -> bool: return not _find_all("VoidOrbShot").is_empty(), 60)
	remove_abilities()
	var orb: VoidOrbShot = _find_all("VoidOrbShot")[0]
	var jumps: int = orb.runner.jumps_left
	var least: int = jumps
	var longest: float = 0.0
	var last: Vector3 = orb.global_position
	for n in 900:
		if not is_instance_valid(orb):
			break
		longest = maxf(longest, orb.global_position.distance_to(last))
		last = orb.global_position
		least = orb.runner.jumps_left
		await physics_frame
	check("the orb goes through wounds", least < jumps and longest > 5.0, "%d of %d times, %.0f m" % [jumps - least, jumps, longest])
	check("and then implodes", not is_instance_valid(orb))
	check("it does not use the rule", vein.exit_count == 0)
	await _start()
	spawn_tough(NEAR)
	_use_fusion(&"void_orb")
	check("it works with nobody wounded", await _wait_for(func() -> bool: return player.damage_log.get_amount(&"void_orb") > 0.0, 120))


func _test_red_cell() -> void:
	section("Red Cell")
	await _start()
	await _hold_crowd(Vector3(0.0, 0.0, -6.0), 8, 1.2)
	var far: Array[Foe] = []
	for n in 3:
		far.append(_wounded(Vector3(-3.0 + n * 3.0, 0.0, -15.5), 7))
	var weak: Foe = _wounded(Vector3(5.0, 0.0, -14.0), 3)
	_use_fusion(&"rift_prison")
	await _wait_for(func() -> bool: return not _find_all("RiftCell").is_empty(), 60)
	remove_abilities()
	var cell: RiftCell = _find_all("RiftCell")[0]
	var center: Vector3 = cell.global_position
	var radius: float = cell.radius
	await _wait_for(func() -> bool: return cell.red_cell.pulls_left <= 5, 230)
	var inside: int = far.filter(func(foe: Foe) -> bool: return RiftSpots.flat_distance(foe.get_position(), center) <= radius).size()
	check("the badly wounded are pulled in, one by one", inside == 3, "%d of 3" % inside)
	check("one with three wounds is not", RiftSpots.flat_distance(weak.get_position(), center) > radius)


func _test_burrowers() -> void:
	section("Burrowers")
	await _start()
	var host: Foe = _wounded(NEAR, 0)
	var far: Foe = _wounded(FAR, 2)
	_use_fusion(&"leech_swarm")
	await _wait_for(func() -> bool: return not _find_all("Leech").is_empty(), 60)
	for ability in player.loadout.get_abilities():
		ability.set_physics_process(false)
	var leech: Leech = _find_all("Leech")[0]
	leech.hunt(Prey.of_index(horde, host.get_index()))
	leech.set("gives_birth", Callable())
	# One alone: several open ten wounds, which burst and leave no way out.
	for other in _find_all("Leech"):
		if other != leech:
			other.free()
	var came_out: bool = await _wait_for(func() -> bool:
		# A wound closes after a few seconds, and the leech needs longer.
		if horde.wounds.get_count(far.get_index()) < 2:
			horde.wounds.open(far.get_index(), 1, 1.0)
		return is_instance_valid(leech) and leech.state == Leech.State.RETURNING, 400)
	check("a leech comes out of the furthest one", came_out and leech.global_position.distance_to(far.get_position()) < 3.0 and _is_hurt(far), "%s, %.1f m, %d wounds, host %d" % [came_out, leech.global_position.distance_to(far.get_position()) if is_instance_valid(leech) else -1.0, horde.wounds.get_count(far.get_index()), horde.wounds.get_count(host.get_index())])
	check("and flies home", await _wait_for(func() -> bool: return _find_all("Leech").is_empty(), 300))


func _test_heart() -> void:
	section("Heart of the Abyss")
	await _start()
	for n in 10:
		_wounded(Vector3(0.0, 0.0, -6.0) + _around(n, 10, 1.5), 0)
	var far: Foe = _wounded(Vector3(-8.0, 0.0, -13.0), 1)
	var whole: Foe = _wounded(Vector3(8.0, 0.0, -13.0), 0)
	var ability: Ability = _use(&"heart_of_the_abyss", 0, 0, 1)
	await _wait_for(func() -> bool: return not _find_all("AbyssHeart").is_empty(), 60)
	ability.set_physics_process(false)
	var heart: AbyssHeart = _find_all("AbyssHeart")[0]
	await _wait_for(func() -> bool: return heart.beats >= 3, 240)
	check("each beat wounds one who Bleeds far off", horde.wounds.get_count(far.get_index()) >= 4, "%d wounds" % horde.wounds.get_count(far.get_index()))
	check("one who does not Bleed there is spared", not _is_hurt(whole))
	var started: int = 0
	for index in horde.query_circle(heart.global_position, 3.5):
		started += int(horde.wounds.get_count(index) > 0)
	check("some beneath it begin to Bleed", started >= 5, "%d" % started)
	check("it ends after six seconds", await _wait_for(func() -> bool: return _find_all("AbyssHeart").is_empty(), 400))
	for n in 2:
		ability.set("_cooldown_left", 0.0)
		ability.set_physics_process(true)
		var is_back: bool = await _wait_for(func() -> bool: return not _find_all("AbyssHeart").is_empty(), 60)
		check("it is cast again", is_back)
		_find_all("AbyssHeart")[0].free()


func _test_exit_wound() -> void:
	section("Exit Wound")
	await _start()
	TrainingBuild.set_class(player, &"riftblood_occultist", 1)
	for time in 3:
		await _clean_up()
		for n in 36:
			_wounded(OPEN_GROUND + _around(n, 36, 2.0 + n % 3), 0)
		var brute: Foe = Foe.from_swarm(horde, _spawn_brute(OPEN_GROUND + Vector3(2.0, 0.0, 2.0)))
		var exit: Foe = _wounded(_ahead(12.0), 6)
		horde.bodies.hold(exit.get_index(), 9.0)
		await _press()
		var thrown: WoundThrow = _find_all("WoundThrow")[0]
		await _wait_for(func() -> bool: return thrown.thrown_count >= 30, 200)
		check("thirty bodies are thrown out", thrown.thrown_count == 30, "%d" % thrown.thrown_count)
		check("and hurt the one they come out of", _is_hurt(exit))
		await frames(90)
		var far_off: int = horde.get_count() - _count_at(OPEN_GROUND, 5.5)
		check("everybody is somewhere else, alive", far_off >= 25 and horde.get_count() == 38 and horde.status.rift.held_count == 0 and _is_everybody_safe(), "%d far off" % far_off)
		check("a heavy one stays", brute.get_position().distance_to(OPEN_GROUND) < 5.0 and rift.is_corrupted(brute.get_index()))
	await _clean_up()
	var knight: BigEnemy = _add_boss(_ahead(10.0))
	knight.get_node("AI").set_physics_process(false)
	horde.wounds.open_boss(knight, 2, 1.0)
	knight.health.take_damage(knight.health.get_current_health() - 5.0)
	for n in 20:
		_wounded(OPEN_GROUND + _around(n, 20, 2.0), 0)
	await _press()
	await _wait_for(func() -> bool: return _find_all("WoundThrow").is_empty(), 200)
	check("the bodies cannot kill a boss", knight.is_alive())
	knight.free()
	await _clean_up()
	_wounded(OPEN_GROUND + Vector3(1.5, 0.0, 0.0), 0)
	await _press()
	await _wait_for(func() -> bool: return _find_all("WoundThrow").is_empty(), 200)
	check("with nobody wounded they drop 10 m away", _count_at(_ahead(10.0), 7.0) == 1)


func _test_class_line() -> void:
	section("The class line")
	await _start()
	TrainingBuild.set_class(player, &"riftblood_occultist", 3)
	await _clean_up()
	var exit: Foe = _wounded(_ahead(13.0), 6)
	horde.bodies.hold(exit.get_index(), 9.0)
	await _press()
	var thrown: WoundThrow = _find_all("WoundThrow")[0]
	await frames(40)
	for n in 20:
		horde.bodies.hold(_wounded(thrown.global_position + _around(n, 20, 0.6), 0).get_index(), 5.0)
	await _wait_for(func() -> bool: return thrown.thrown_count >= 15, 200)
	check("Epic: those who run into the tear are thrown out as well", thrown.thrown_count == 15, "%d" % thrown.thrown_count)
	check("and then it shuts", await _wait_for(func() -> bool: return _find_all("WoundThrow").is_empty(), 60))
	TrainingBuild.set_class(player, &"riftblood_occultist", 5)
	# The Blood Reaper underneath would wound and kill everybody here.
	player.traits.remove(&"red_harvest")
	player.traits.remove(&"ripe")
	await _clean_up()
	var near: Foe = _wounded(NEAR, 1)
	for n in 5:
		_wounded(FAR + Vector3(n * 3.0 - 6.0, 0.0, 0.0), 1)
	await _press()
	check("Mythic: every wound is a door", vein.is_wide() and not _find_all("WorldWound").is_empty())
	await _wait_for(func() -> bool: return _find_all("WoundThrow").is_empty(), 400)
	var before: int = vein.exit_count
	near = _wounded(OPEN_GROUND + Vector3(0.0, 0.0, 2.0), 1)
	await frames(62)
	near.strike(_make_hit(5.0, Schools.School.VOID), Vector3.FORWARD)
	await frames(3)
	check("and a hit comes out of three", vein.exit_count - before == 3, "%d" % (vein.exit_count - before))
	check("for eight seconds", await _wait_for(func() -> bool: return not vein.is_wide(), 500))
	TrainingBuild.clear_class(player)


# --- Helpers ----------------------------------------------------------------

func _start() -> void:
	TrainingBuild.unlock_fusion(player, &"open_vein")
	await _clean_up()
	TrainingBuild.clear_class(player)
	vein = OpenVeinRule.find(self)
	vein.exit_count = 0


func _clean_up() -> void:
	for kind in OWN:
		for node in _find_all(kind):
			node.free()
	remove_abilities()
	await clear_horde()
	await place(OPEN_GROUND)
	# Long enough for the limit per second to run out.
	await frames(62)
	rift = RiftRules.find(self)


func _use_fusion(id: StringName) -> void:
	TrainingBuild.set_ability(player, id, AbilityTier.Tier.EPIC, 0, 1, true).set("_cooldown_left", 0.03)


## Somebody who stands still and has this many wounds.
func _wounded(at: Vector3, wounds: int) -> Foe:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	horde.wounds.open(index, wounds, 1.0)
	return Foe.from_swarm(horde, index)


func _is_hurt(foe: Foe) -> bool:
	return foe.get_health_share() < 1.0


func _ahead(distance: float) -> Vector3:
	return OPEN_GROUND + SkillAim.get_flat_direction(player) * distance


func _press() -> void:
	await frames(3)
	var skill: ManualSkill = player.skills.get_skill(PRIMARY)
	skill.make_ready()
	skill.press()
	await frames(1)
