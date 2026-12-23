extends "res://tests/void_harness.gd"
## Tests the Devouring Abyss Fusion (Void + Soul): how the hole follows, how
## souls feed it, who falls in, the three transformations, The Thing Below,
## By the Fingertips and the class line.
## Run with: tests/run_all.sh devouring_abyss

const OWN: Array[String] = ["SoulChain", "VoidOrbShot", "LooseTooth", "ThingBreach", "HangingCrowd"]

var rule: AbyssRule
var hole: HungryHole
var marks: MarkRules


func _run_tests() -> void:
	await _test_following()
	await _test_feeding()
	await _test_falling()
	await _test_anchor_chain()
	await _test_loose_tooth()
	await _test_far_breath()
	await _test_thing_below()
	await _test_fingertips()
	await _test_class_line()
	await _test_the_end()


func _test_following() -> void:
	section("The hole follows")
	await _start()
	var nearest: Array[float] = [99.0]
	var watch: Callable = func() -> void: nearest[0] = minf(nearest[0], _get_gap())
	for action: String in ["move_left", "move_right", "move_back", "move_forward"]:
		hole.fill = 1.0
		await place(OPEN_GROUND)
		await frames(20)
		var before: Vector3 = player.global_position
		nearest[0] = 99.0
		Input.action_press(action)
		for n in 60:
			await physics_frame
			watch.call()
		var way: Vector3 = RiftSpots.flat(player.global_position - before).normalized()
		var offset: Vector3 = RiftSpots.flat(hole.global_position - player.global_position)
		Input.action_release(action)
		check("%s: it is behind" % action, offset.normalized().dot(way) < -0.4, "%.2f" % offset.normalized().dot(way))
		check("3 to 7.5 m away, never under the player", offset.length() > 3.0 and offset.length() < 7.6 and nearest[0] > 0.6, "%.1f m, rim came to %.1f m" % [offset.length(), nearest[0]])
	hole.jump_to(OPEN_GROUND + Vector3(0.0, 0.0, -13.0))
	check("sent away, it drifts back", await _wait_for(func() -> bool: return hole.global_position.distance_to(player.global_position) < 7.0, 180))


func _test_feeding() -> void:
	section("Souls feed it")
	await _start()
	check("unfed it is 1.5 m wide", is_equal_approx(hole.radius, 0.75), "%.2f" % (hole.radius * 2.0))
	var held: int = player.souls.current
	for n in 6:
		_kill(_still(hole.global_position + _around(n, 6, 3.5)))
	check("souls near it go in", await _wait_for(func() -> bool: return rule.fed_count == 6, 120), "%d" % rule.fed_count)
	check("and it is wider", hole.fill > 0.3, "%.2f" % hole.fill)
	check("they still pay the player", player.souls.current > held)
	var fed: int = rule.fed_count
	_kill(_still(hole.global_position + (OPEN_GROUND - hole.global_position).normalized() * 13.0))
	await frames(60)
	check("a soul far off does not feed it", rule.fed_count == fed)
	hole.fill_up()
	await frames(60)
	check("it grows to 5 m", hole.radius > 2.2, "%.2f" % (hole.radius * 2.0))
	await frames(570)
	check("and shrinks back in ten seconds", hole.radius < 0.8, "%.2f" % (hole.radius * 2.0))


func _test_falling() -> void:
	section("Who falls in")
	for time in 3:
		await _start()
		hole.open_at(_ahead(7.0), 6.0)
		await frames(30)
		var well: Foe = _still(hole.global_position)
		var brute: int = _spawn_brute(hole.global_position + Vector3(1.0, 0.0, 0.0))
		var heavy: Foe = Foe.from_swarm(horde, brute)
		horde.agents.speeds[brute] = 0.0
		var weak: Array[Foe] = []
		for n in 24:
			weak.append(_worn(hole.global_position + _around(n, 24, 1.6)))
		await frames(40)
		var gone: int = weak.filter(func(foe: Foe) -> bool: return not foe.is_alive()).size()
		check("ten Fading fall in within a second", gone > 5 and gone <= 10, "%d" % gone)
		check("a healthy one is only Marked", well.is_alive() and well.get_health_share() == 1.0 and marks.is_marked(well.get_index()))
		check("a heavy one is bitten", heavy.is_alive() and heavy.get_health_share() < 1.0 and heavy.get_health_share() > 0.9)
		await _wait_for(func() -> bool: return weak.all(func(foe: Foe) -> bool: return not foe.is_alive()), 200)
		check("the others follow", weak.all(func(foe: Foe) -> bool: return not foe.is_alive()))
		check("nobody is left under the floor", rule.falls.count() == 0 and _count_below() == 0)
	await _start()
	hole.open_at(_ahead(7.0), 4.0)
	await frames(20)
	var boss: BigEnemy = _add_boss(hole.global_position)
	var full: float = boss.health.get_ratio()
	await frames(30)
	var lost: float = full - boss.health.get_ratio()
	check("a boss is Marked and bitten once", marks.is_boss_marked(boss) and lost > 0.005 and lost < 0.02, "%.3f" % lost)
	boss.free()


func _test_anchor_chain() -> void:
	section("Anchor Chain")
	await _start()
	var row: Array[Foe] = []
	for n in 6:
		row.append(_still(_ahead(5.0) + _around(n, 6, 1.0)))
	_use_fusion(&"soul_chains")
	check("a chain closes", await _wait_for(func() -> bool: return not _find_all("SoulChain").is_empty(), 60))
	remove_abilities()
	await frames(110)
	var near: int = row.filter(func(foe: Foe) -> bool: return foe.is_alive() and RiftSpots.flat_distance(foe.get_position(), hole.global_position) < 2.5).size()
	check("the hole drags them to itself", near >= 4, "%d" % near)
	await _start()
	var brute: int = _spawn_brute(_ahead(7.0))
	horde.agents.speeds[brute] = 0.0
	var heavy: Foe = Foe.from_swarm(horde, brute)
	_still(_ahead(9.0))
	_use_fusion(&"soul_chains")
	await _wait_for(func() -> bool: return not _find_all("SoulChain").is_empty(), 60)
	remove_abilities()
	await frames(80)
	check("a heavy one holds the hole", RiftSpots.flat_distance(heavy.get_position(), hole.global_position) < 0.6, "%.1f m" % RiftSpots.flat_distance(heavy.get_position(), hole.global_position))
	check("until the chain ends", await _wait_for(func() -> bool: return hole.pinned == null, 400))


func _test_loose_tooth() -> void:
	section("Loose Tooth")
	await _start()
	for n in 5:
		_still(_ahead(9.0) + _around(n, 5, 1.0))
	_use_fusion(&"void_orb")
	check("a small hole stays", await _wait_for(func() -> bool: return not _find_all("LooseTooth").is_empty(), 240))
	remove_abilities()
	var tooth: LooseTooth = _find_all("LooseTooth")[0]
	LooseTooth.open(self, tooth.global_position + Vector3(2.0, 0.0, 0.0))
	await frames(2)
	check("there is only one", _find_all("LooseTooth").size() == 1)
	tooth = _find_all("LooseTooth")[0]
	var weak: Foe = _worn(tooth.global_position)
	check("it takes the Fading too", await _wait_for(func() -> bool: return not weak.is_alive(), 60))
	hole.fill = 0.0
	hole.jump_to(tooth.global_position + Vector3(1.5, 0.0, 0.0))
	await frames(3)
	check("the two become one, at full width", _find_all("LooseTooth").is_empty() and hole.fill > 0.98)


func _test_far_breath() -> void:
	section("Far Breath")
	for time in 3:
		await _start()
		var crowd: Array[Foe] = []
		for n in 16:
			crowd.append(_still(hole.global_position + _around(n, 16, 2.5)))
		_use_fusion(&"null_field")
		await _wait_for(func() -> bool: return crowd.any(_is_hurt), 60)
		remove_abilities()
		await frames(14)
		var near: int = crowd.filter(func(foe: Foe) -> bool: return horde.status.rift.was_moved(foe.get_index()) and RiftSpots.flat_distance(foe.get_position(), hole.global_position) < 1.5).size()
		check("a pulse brings up to ten to the rim", near >= 7 and near <= 10, "%d" % near)


func _test_thing_below() -> void:
	section("The Thing Below")
	for time in 3:
		await _start()
		var away: Vector3 = RiftSpots.flat(OPEN_GROUND - hole.global_position).normalized()
		var group: Vector3 = hole.global_position + away * 11.0
		var crowd: Array[Foe] = []
		for n in 12:
			crowd.append(_still(group + _around(n, 12, 1.2)))
		var weak: Foe = _worn(group)
		_use(&"the_thing_below", 0, 0, 1)
		check("it breaches", await _wait_for(func() -> bool: return not _find_all("ThingBreach").is_empty(), 60))
		remove_abilities()
		check("the hole is where it dived", await _wait_for(func() -> bool: return RiftSpots.flat_distance(hole.global_position, group) < 3.0, 120))
		check("it hurt the group", crowd.filter(_is_hurt).size() >= 9, "%d" % crowd.filter(_is_hurt).size())
		check("and took the Fading one", await _wait_for(func() -> bool: return not weak.is_alive(), 40))
		check("then it is gone", await _wait_for(func() -> bool: return _find_all("ThingBreach").is_empty(), 90))


func _test_fingertips() -> void:
	section("By the Fingertips")
	await _start()
	TrainingBuild.set_class(player, &"hollow_reaper", 1)
	for time in 3:
		await _clean_up()
		var aim: Vector3 = _get_aim()
		var crowd: Array[Foe] = []
		for n in 45:
			crowd.append(_still(aim + RiftSpots.slot(n, 0.36)))
		await _press()
		await frames(30)
		var hangers: HangingCrowd = _find_all("HangingCrowd")[0]
		check("thirty hang at most", hangers.count_hanging() == 30, "%d" % hangers.count_hanging())
		check("low, and Marked", _count_below(0.5) == 30 and crowd.filter(func(foe: Foe) -> bool: return marks.is_marked(foe.get_index())).size() >= 30, "%d" % _count_below(0.5))
		var slipping: Array[Foe] = crowd.filter(func(foe: Foe) -> bool: return horde.bodies.has(foe.get_index(), HordeBodies.Flag.HANGING)).slice(0, 3)
		for foe in slipping:
			horde.agents.healths[foe.get_index()] = TOUGH * 0.1
		await frames(45)
		check("the Fading lose their grip", slipping.all(func(foe: Foe) -> bool: return not foe.is_alive()))
		check("it ends", await _wait_for(func() -> bool: return _find_all("HangingCrowd").is_empty(), 200))
		await frames(60)
		check("the rest climb out, onto floor", horde.get_count() == 42 and _count_below() == 0 and _is_everybody_safe(), "%d, %d below" % [horde.get_count(), _count_below()])


func _test_class_line() -> void:
	section("The class line")
	await _start()
	TrainingBuild.set_class(player, &"hollow_reaper", 3)
	await _clean_up()
	await _press()
	var from: Vector3 = hole.global_position
	var rig: CameraRig = player.get_node("CameraPivot")
	var yaw: float = rig.get_yaw()
	rig.set_look_angles(yaw + 0.6, rig.get_pitch())
	await frames(60)
	check("Epic: the hole goes where the player looks", hole.global_position.distance_to(from) > 2.0, "%.1f m" % hole.global_position.distance_to(from))
	rig.set_look_angles(yaw, rig.get_pitch())
	TrainingBuild.set_class(player, &"hollow_reaper", 5)
	await _clean_up()
	var aim: Vector3 = _get_aim()
	for n in 12:
		_still(aim + RiftSpots.slot(n, 0.4))
	await _press()
	check("Mythic: those left fall in", await _wait_for(func() -> bool: return horde.get_count() == 0, 240), "%d left" % horde.get_count())
	check("and come up again", await _wait_for(func() -> bool: return horde.get_count() >= 10, 180), "%d" % horde.get_count())
	var fading: int = 0
	for index in horde.get_count():
		if marks.is_fading(index):
			fading += 1
	check("Marked and Fading", fading >= 10, "%d" % fading)
	check("nobody is lost", horde.status.rift.held_count == 0)
	TrainingBuild.clear_class(player)


func _test_the_end() -> void:
	section("Without the Fusion")
	await _start()
	hole.open_at(_ahead(7.0), 6.0)
	await frames(25)
	for n in 6:
		_worn(hole.global_position + _around(n, 6, 1.0))
	await frames(8)
	player.traits.remove(&"devouring_abyss")
	await frames(50)
	check("the hole is gone and nobody stays under the floor", AbyssRule.find(self) == null and _find_all("HungryHole").is_empty() and _count_below() == 0)
	player.traits.add(&"devouring_abyss")


# --- Helpers ----------------------------------------------------------------

func _start() -> void:
	TrainingBuild.unlock_fusion(player, &"devouring_abyss")
	await _clean_up()
	TrainingBuild.clear_class(player)


func _clean_up() -> void:
	for kind in OWN:
		for node in _find_all(kind):
			node.free()
	remove_abilities()
	await frames(2)
	await clear_horde()
	await place(OPEN_GROUND)
	await frames(65)
	rule = AbyssRule.find(self)
	hole = rule.hole
	hole.set("_held", 0.0)
	hole.pinned = null
	hole.stay(0.0)
	hole.fill = 0.0
	await frames(60)
	rule.fed_count = 0
	marks = MarkRules.find(self)
	# Souls count only for a player with a Soul card.
	player.loadout.set_all_school_cards({Schools.School.SOUL: 1})
	player.souls.current = 0
	player.souls.set("_trickle_wait", -9.0)


func _use_fusion(id: StringName) -> void:
	TrainingBuild.set_ability(player, id, AbilityTier.Tier.EPIC, 0, 1, true).set("_cooldown_left", 0.03)


func _still(at: Vector3) -> Foe:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return Foe.from_swarm(horde, index)


## One that is Marked and Fading.
func _worn(at: Vector3) -> Foe:
	var foe: Foe = _still(at)
	marks.mark(foe.get_index(), 20.0)
	horde.agents.healths[foe.get_index()] = TOUGH * 0.1
	return foe


func _kill(foe: Foe) -> void:
	marks.mark_foe(foe)
	foe.strike(_make_hit(TOUGH * 9.0, Schools.School.SOUL), Vector3.ZERO)


func _is_hurt(foe: Foe) -> bool:
	return foe.get_health_share() < 1.0


func _get_gap() -> float:
	return RiftSpots.flat_distance(hole.global_position, player.global_position) - hole.radius


func _count_below(depth: float = 0.15) -> int:
	var count: int = 0
	for index in horde.get_count():
		var place: Vector3 = horde.agents.positions[index]
		if horde.nav.height_at(place) - place.y > depth:
			count += 1
	return count


func _ahead(distance: float) -> Vector3:
	return OPEN_GROUND + SkillAim.get_flat_direction(player) * distance


## Where the skill will open the hole.
func _get_aim() -> Vector3:
	var way: Vector3 = RiftSpots.flat(SkillAim.get_ground_point(player, 16.0) - player.global_position)
	return player.global_position + (way if way.length() > 3.6 else SkillAim.get_flat_direction(player) * 3.6)


func _press() -> void:
	await frames(3)
	var skill: ManualSkill = player.skills.get_skill(PRIMARY)
	skill.make_ready()
	skill.press()
	await frames(1)
