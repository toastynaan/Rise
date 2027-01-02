extends "res://tests/void_harness.gd"
## Tests the Dimensional Storm Fusion (Lightning + Void): the bolt that
## follows a relocated enemy and its limits, the three transformations,
## Crossed Skies, Banishing Thunder and the class line.
## Run with: tests/run_all.sh dimensional_storm

const FROM: Vector3 = Vector3(-6.0, 0.0, -5.0)
const TO: Vector3 = Vector3(6.0, 0.0, -5.0)
const BETWEEN: Vector3 = Vector3(0.0, 0.0, -5.0)
const OWN: Array[String] = ["SkyCrossing", "BanishedRing", "StormWheel", "Snapback", "Collapse", "StormCloud"]

var storm: DimensionalStormRule


func _run_tests() -> void:
	await _test_rule()
	await _test_limits()
	await _test_storm_door()
	await _test_snapback()
	await _test_storm_below()
	await _test_crossed_skies()
	await _test_banishing_thunder()
	await _test_class_line()


func _test_rule() -> void:
	section("Lightning follows")
	await _start()
	var moved: Foe = _still(FROM)
	var between: Foe = _still(BETWEEN)
	var aside: Foe = _still(BETWEEN + Vector3(0.0, 0.0, 4.0))
	_charge(moved)
	rift.relocate(moved.get_index(), TO)
	await frames(6)
	check("a bolt strikes those between", storm.bolt_count == 1 and _is_hurt(between))
	check("not the one it follows, nor those aside", not _is_hurt(moved) and not _is_hurt(aside))
	check("it Shocks nobody", not horde.status.shock.is_shocked(between.get_index()))
	check("the one it follows stays Shocked", horde.status.shock.is_shocked(moved.get_index()))
	await _start()
	moved = _still(FROM)
	rift.relocate(moved.get_index(), TO)
	await frames(6)
	check("no bolt without a Shock", storm.bolt_count == 0)
	await _start()
	moved = _still(FROM)
	_charge(moved)
	rift.relocate(moved.get_index(), FROM + Vector3(0.8, 0.0, 0.0))
	await frames(6)
	check("no bolt for a step to the side", storm.bolt_count == 0)


func _test_limits() -> void:
	section("Its limits")
	await _start()
	for n in 10:
		var foe: Foe = _still(FROM + Vector3(0.0, 0.0, n * 0.8))
		_charge(foe)
		rift.relocate(foe.get_index(), TO + Vector3(0.0, 0.0, n * 0.8))
	await frames(20)
	check("at most six bolts at once", storm.bolt_count == DimensionalStormRule.BOLTS_PER_SECOND, "%d" % storm.bolt_count)
	await frames(60)
	check("the others wait their turn", storm.bolt_count == 10, "%d" % storm.bolt_count)
	await _start()
	var row: Array[Foe] = []
	for n in 18:
		row.append(_still(Vector3(-5.0 + n * 0.55, 0.0, -5.0)))
	var knight: BigEnemy = _add_boss(Vector3(4.6, 0.0, -5.0))
	knight.get_node("AI").set_physics_process(false)
	var moved: Foe = _still(FROM)
	_charge(moved)
	rift.relocate(moved.get_index(), TO + Vector3(3.0, 0.0, 0.0))
	await frames(6)
	var hurt: int = row.filter(_is_hurt).size() + int(knight.health.get_ratio() < 1.0)
	check("ten enemies for each bolt", hurt == DimensionalStormRule.MOST_STRUCK, "%d" % hurt)
	check("a boss in the way is one of them", knight.health.get_ratio() < 1.0)
	knight.free()


func _test_storm_door() -> void:
	section("Storm Door")
	await _start()
	await _hold_crowd(Vector3(0.0, 0.0, -14.0), 6, 1.5)
	for n in 24:
		horde.spawn(0, Vector3(n % 8 - 3.5, 0.0, -5.0 - n / 8))
	_use_fusion(&"rift_portal")
	var has_opened: bool = await _wait_for(func() -> bool: return not Portals.of(self).all.is_empty(), 90)
	check("the portal opens", has_opened)
	check("lightning chases those who go through", await _wait_for(func() -> bool: return storm.bolt_count >= 2, 420), "%d bolts" % storm.bolt_count)


func _test_snapback() -> void:
	section("Snapback")
	await _start()
	var homes: Dictionary = {}
	for n in 16:
		var home: Vector3 = Vector3(0.0, 0.0, -6.0) + _around(n, 16, 2.7)
		homes[_still(home)] = home
	_use_fusion(&"spatial_collapse")
	await _wait_for(func() -> bool: return not _find_all("Snapback").is_empty(), 90)
	remove_abilities()
	check("the fold happens", not _find_all("Snapback").is_empty())
	var center: Vector3 = (_find_all("Snapback")[0] as Snapback).global_position
	await frames(45)
	check("everybody is in one heap", _count_at(center, 2.6) >= 13, "%d" % _count_at(center, 2.6))
	# Measured as they land: the crowd may push the first ones a little while
	# the others follow.
	var landed: Array[float] = []
	var note_landing: Callable = func(moves: Array[RiftMove]) -> void:
		for move in moves:
			for home: Vector3 in homes.values():
				if move.to.distance_to(home) < 0.6:
					landed.append(move.to.distance_to(home))
					break
	horde.status.rift.moved.connect(note_landing)
	check("then they are put back", await _wait_for(func() -> bool: return _find_all("Snapback").is_empty(), 260))
	await frames(5)
	horde.status.rift.moved.disconnect(note_landing)
	check("twelve of them land where they stood", landed.size() >= 11 and landed.size() <= 12, "%d" % landed.size())
	check("lightning follows each", storm.bolt_count >= 11 and storm.bolt_count <= 12, "%d" % storm.bolt_count)


func _test_storm_below() -> void:
	section("Storm Below")
	await _start()
	await _hold_crowd(Vector3(0.0, 0.0, -6.0), 14, 2.0)
	var second: Array[Foe] = []
	for n in 9:
		second.append(_still(Vector3(13.0, 0.0, -9.0) + _around(n, 9, 1.4)))
	_use_fusion(&"lightning_strike")
	await _wait_for(func() -> bool: return not _find_all("StormCloud").is_empty(), 90)
	remove_abilities()
	var cloud: StormCloud = _find_all("StormCloud")[0]
	check("bolts come up under the second group", await _wait_for(func() -> bool: return is_instance_valid(cloud) and cloud.below.strike_count >= 3, 420))
	check("and hurt it", second.filter(_is_hurt).size() >= 2)
	await _start()
	await _hold_crowd(Vector3(0.0, 0.0, -6.0), 14, 2.0)
	_use_fusion(&"lightning_strike")
	check("with one group the storm still strikes", await _wait_for(func() -> bool: return player.damage_log.get_amount(&"lightning_strike") > 0.0, 240))


func _test_crossed_skies() -> void:
	section("Crossed Skies")
	for time in 3:
		await _start()
		var near: Array[Foe] = []
		var far: Array[Foe] = []
		for n in 8:
			near.append(_still(OPEN_GROUND + Vector3(n - 3.5, 0.0, -2.5)))
			far.append(_still(OPEN_GROUND + Vector3(n - 3.5, 0.0, -13.0)))
		var middle: Array[Foe] = []
		for n in 9:
			middle.append(_still(OPEN_GROUND + Vector3(n % 3 - 1.0, 0.0, -7.0 - n / 3)))
		var brute: Foe = Foe.from_swarm(horde, _spawn_brute(OPEN_GROUND + Vector3(3.0, 0.0, 1.5)))
		var ability: Ability = _use(&"crossed_skies", 0, 0, 1)
		await _wait_for(func() -> bool: return not _find_all("SkyCrossing").is_empty(), 90)
		ability.set_physics_process(false)
		await _wait_for(func() -> bool: return _find_all("SkyCrossing").is_empty(), 260)
		await frames(3)
		var gone: int = near.filter(func(foe: Foe) -> bool: return foe.get_position().distance_to(OPEN_GROUND) > 9.0).size()
		var come: int = far.filter(func(foe: Foe) -> bool: return foe.get_position().distance_to(OPEN_GROUND) < 6.0).size()
		check("eight trade places with eight", gone == 8 and come == 8, "%d and %d" % [gone, come])
		check("one bolt for each pair", storm.bolt_count == 8, "%d" % storm.bolt_count)
		check("the bolts cross in the middle", middle.filter(_is_hurt).size() >= 5)
		check("all who traded are Shocked", (near + far).all(func(foe: Foe) -> bool: return horde.status.shock.is_shocked(foe.get_index())))
		check("a heavy one stays", brute.get_position().distance_to(OPEN_GROUND) < 5.0)


func _test_banishing_thunder() -> void:
	section("Banishing Thunder")
	await _start()
	TrainingBuild.set_class(player, &"riftstorm_mage", 1)
	for time in 3:
		await _clean_up()
		storm.bolt_count = 0
		for n in 26:
			_still(_ahead(3.0) + Vector3(n % 7 - 3.0, 0.0, -(n / 7)) * 0.8)
		await _press()
		var ring: BanishedRing = _find_all("BanishedRing")[0]
		check("twenty vanish", ring.store.get_count() == 20, "%d" % ring.store.get_count())
		var center: Vector3 = ring.global_position
		var radius: float = ring.radius
		await _wait_for(func() -> bool: return not is_instance_valid(ring) or not ring.serials.is_empty(), 90)
		var in_ring: int = ring.serials.filter(func(serial: int) -> bool:
			var index: int = horde.agents.find(serial)
			return index != -1 and absf(RiftSpots.flat_distance(horde.agents.positions[index], center) - radius) < 2.0).size()
		check("they stand in a wide ring", in_ring >= 17, "%d" % in_ring)
		check("a bolt runs to each, past the limit", storm.bolt_count == ring.serials.size() and storm.bolt_count >= 18, "%d" % storm.bolt_count)
		check("nobody is lost", horde.get_count() == 26 and _is_everybody_safe(), "%d %s" % [horde.get_count(), _is_everybody_safe()])
	await _clean_up()
	storm.bolt_count = 0
	await _press()
	await _wait_for(func() -> bool: return _find_all("BanishedRing").is_empty(), 200)
	check("with nobody in front one bolt runs to the point", storm.bolt_count == 1, "%d" % storm.bolt_count)


func _test_class_line() -> void:
	section("The class line")
	await _start()
	TrainingBuild.set_class(player, &"riftstorm_mage", 3)
	await _clean_up()
	_row_ahead()
	await _press()
	var ring: BanishedRing = _find_all("BanishedRing")[0]
	var center: Vector3 = ring.global_position
	check("Epic: the ring folds in", await _wait_for(func() -> bool: return _count_at(center, 2.6) >= 14, 220), "%d" % _count_at(center, 2.6))
	check("and it ends", await _wait_for(func() -> bool: return _find_all("BanishedRing").is_empty(), 120))
	await _clean_up()
	TrainingBuild.set_class(player, &"riftstorm_mage", 5)
	await _clean_up()
	_row_ahead()
	await _press()
	check("Mythic: the wheel turns", await _wait_for(func() -> bool: return not _find_all("StormWheel").is_empty(), 120))
	center = (_find_all("StormWheel")[0] as StormWheel).global_position
	var late: Foe = _still(center + Vector3(3.5, 0.0, 0.0))
	check("and strikes who stands in it", await _wait_for(func() -> bool: return _is_hurt(late), 200))
	check("for five seconds", await _wait_for(func() -> bool: return _find_all("StormWheel").is_empty(), 330))
	TrainingBuild.clear_class(player)


# --- Helpers ----------------------------------------------------------------

func _start() -> void:
	TrainingBuild.unlock_fusion(player, &"dimensional_storm")
	await _clean_up()
	TrainingBuild.clear_class(player)
	storm = DimensionalStormRule.find(self)
	storm.bolt_count = 0


func _clean_up() -> void:
	for kind in OWN:
		for node in _find_all(kind):
			node.free()
	remove_abilities()
	Portals.of(self).close_all(false)
	# Whoever was let out just now is found from the next tick on.
	await frames(2)
	await clear_horde()
	await place(OPEN_GROUND)
	# Long enough for the limit per second to run out.
	await frames(80)
	rift = RiftRules.find(self)


func _use_fusion(id: StringName) -> void:
	TrainingBuild.set_ability(player, id, AbilityTier.Tier.EPIC, 0, 1, true).set("_cooldown_left", 0.03)


func _still(at: Vector3) -> Foe:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return Foe.from_swarm(horde, index)


func _row_ahead() -> void:
	for n in 20:
		_still(_ahead(3.0) + Vector3(n % 7 - 3.0, 0.0, -(n / 7)) * 0.8)


func _charge(foe: Foe) -> void:
	horde.status.shock.shock(foe.get_index(), 6.0, 4.0)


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
