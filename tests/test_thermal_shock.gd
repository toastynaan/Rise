extends "res://tests/test_harness.gd"
## Tests the Thermal Shock Fusion (Fire + Frost): bursts and steam, enemies
## that lose the player, the three transformations, Geyser, Pressure Jet and
## the class line.
## Run with: tests/run_all.sh thermal_shock

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const SPOT: Vector3 = Vector3(0.0, 0.0, -5.0)
const BURNING: int = Status.Kind.BURNING
const CHILLED: int = Status.Kind.CHILLED
const FROZEN: int = Status.Kind.FROZEN

var rule: ThermalShockRule:
	get:
		return ThermalShockRule.find(self)
var clouds: SteamClouds:
	get:
		return SteamClouds.find(self)


func _run_tests() -> void:
	await _test_burst()
	await _test_floor()
	await _test_boss()
	await _test_steam()
	await _test_clouds()
	await _test_whiteout()
	await _test_fissure()
	await _test_frostfire()
	await _test_geyser()
	await _test_jet()
	await _test_class_line()


func _test_burst() -> void:
	section("Fire meets ice")
	for fire_first: bool in [true, false]:
		await _reset()
		var first: int = _spawn_still(SPOT)
		var second: int = _spawn_still(SPOT + Vector3(1.5, 0.0, 0.0))
		horde.status.apply(first, BURNING if fire_first else FROZEN, 5.0, 0.1)
		horde.damage_agent(first, _make_hit(FROZEN if fire_first else BURNING), Vector3.ZERO)
		await frames(3)
		check("%s: the neighbour is hurt" % ("ice on fire" if fire_first else "fire on ice"), _loss(second) >= 20.0, "%.0f damage" % _loss(second))
		check("both states end, and steam is left", not _has_any(first) and clouds.all.size() == 1)
	await _reset()
	var walker: int = _spawn_still(SPOT)
	horde.status.apply(walker, BURNING, 5.0, 0.1)
	horde.status.ice.chill(walker, 2.0, 0.4)
	await frames(3)
	check("a chill without a hit counts", clouds.all.size() == 1 and not _has_any(walker))
	await _reset()
	for n in 12:
		horde.status.apply(_spawn_still(SPOT + Vector3(n * 0.1, 0.0, 0.0)), BURNING, 5.0, 0.1)
	await frames(2)
	var before: int = rule.burst_count
	Hits.circle(self, SPOT, 4.0, _make_hit(CHILLED))
	await frames(2)
	check("bursts close together count as one", rule.burst_count - before == 1, "%d" % (rule.burst_count - before))


func _test_floor() -> void:
	section("On the floor")
	await _reset()
	var sheet: IceSheet = IceSheets.lay(self, SPOT, 1.5, 6.0, &"test")
	var patch: FirePatch = FirePatches.light(self, SPOT, 1.0, 6.0, _make_hit(BURNING))
	await _wait_for(func() -> bool: return not clouds.all.is_empty(), 60)
	check("burning floor on ice ends both and steams", not sheet.is_solid() and not patch.is_burning() and clouds.all.size() == 1)


func _test_boss() -> void:
	section("A boss")
	await _reset()
	var knight: BigEnemy = _spawn_knight(SPOT)
	await frames(2)
	knight.take_hit(_make_hit(BURNING), Vector3.FORWARD)
	var health_before: float = knight.health.get_current_health()
	knight.take_hit(_make_hit(CHILLED), Vector3.FORWARD)
	await frames(3)
	check("ice on a burning boss bursts", health_before - knight.health.get_current_health() > 25.0 and not knight.status.has(BURNING) and clouds.all.size() == 1)
	await frames(45)
	knight.take_hit(_make_hit(BURNING), Vector3.FORWARD)
	knight.take_hit(_make_hit(FROZEN), Vector3.FORWARD)
	check("a freeze still makes it Brittle", horde.status.ice.get_boss_ice(knight) != null)
	knight.free()


func _test_steam() -> void:
	section("Enemies lose the player")
	await _reset()
	for n in 60:
		spawn_tough(OPEN_GROUND + Vector3.FORWARD.rotated(Vector3.UP, n) * (1.0 + n * 0.02))
	SteamClouds.lay(self, OPEN_GROUND, 3.0)
	await frames(20)
	check("40 at most", horde.lost.count() == LostEnemies.MOST, "%d" % horde.lost.count())
	await _reset()
	for n in 8:
		spawn_tough(OPEN_GROUND + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 8.0) * 1.5)
	SteamClouds.lay(self, OPEN_GROUND, 3.0)
	await frames(12)
	health.invulnerable = false
	health.heal(10000.0)
	var full: float = health.get_current_health()
	await frames(80)
	check("they do not strike", health.get_current_health() >= full, "%.0f of %.0f" % [health.get_current_health(), full])
	check("they wander off", get_mean_distance() > 1.2, "%.1f m" % get_mean_distance())
	health.invulnerable = true
	var is_back: bool = await _wait_for(func() -> bool: return horde.lost.count() == 0 and get_mean_distance() < 2.0, 300)
	check("they find the player again", is_back, "%.1f m" % get_mean_distance())
	check("and cannot lose them again at once", not horde.lost.lose(0, 2.0))


func _test_clouds() -> void:
	section("Clouds")
	await _reset()
	for n in 11:
		SteamClouds.lay(self, OPEN_GROUND + Vector3(n * 4.0 - 20.0, 0.0, -4.0), 1.5)
	check("eight at most", clouds.all.size() == SteamClouds.CAPACITY)
	await frames(60)
	var cloud: SteamCloud = clouds.all[0]
	var wide: float = cloud.radius
	SteamClouds.lay(self, cloud.position, 2.0)
	check("steam inside a cloud widens it and does not renew it", clouds.all.size() == 8 and cloud.radius > wide and cloud.time_left < 2.1)
	await frames(130)
	check("they are gone after three seconds", clouds.all.is_empty())


func _test_whiteout() -> void:
	section("Whiteout")
	await _reset()
	var weak: Array[int] = []
	for n in 6:
		var index: int = _spawn_still(OPEN_GROUND + Vector3.FORWARD.rotated(Vector3.UP, n) * 2.5)
		horde.agents.healths[index] = TOUGH * 0.3
		if n < 4:
			horde.status.apply(index, CHILLED, 20.0, 0.3)
	TrainingBuild.set_ability(player, &"fire_ring", 3, 0, 0, true)
	await _wait_for(func() -> bool: return horde.get_count() == 2, 200)
	check("the Chilled boil away and the others do not", horde.get_count() == 2, "%d left" % horde.get_count())
	check("they leave steam", clouds.all.size() >= 2, "%d clouds" % clouds.all.size())


func _test_fissure() -> void:
	section("Boiling Fissure")
	await _reset()
	_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -6.0))
	TrainingBuild.set_ability(player, &"glacier_breaker", 3, 0, 0, true)
	await _wait_for(func() -> bool: return not _find_nodes("BoilingRow").is_empty(), 200)
	remove_abilities()
	await clear_horde()
	await frames(30)
	var rows: Array[Node] = _find_nodes("BoilingRow")
	check("the spikes stand and wait", not rows.is_empty() and clouds.all.is_empty())
	var near: Vector3 = OPEN_GROUND + Vector3(0.0, 0.0, -2.0)
	var far: int = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -7.0))
	Hits.circle(self, near, 0.5, _make_hit(BURNING))
	var is_thrown: bool = await _wait_for(func() -> bool: return horde.bodies.has(far, HordeBodies.Flag.FLYING), 80)
	check("fire at one end throws an enemy at the other", is_thrown and _loss(far) > 5.0, "%.0f damage" % _loss(far))
	check("and leaves steam along the row", clouds.all.size() >= 2, "%d clouds" % clouds.all.size())


func _test_frostfire() -> void:
	section("Frostfire")
	await _reset()
	for n in 6:
		_spawn_still(SPOT + Vector3.FORWARD.rotated(Vector3.UP, n) * 0.9)
	TrainingBuild.set_ability(player, &"burning_ground", 3, 0, 0, true)
	var seen: Dictionary = {}
	var before: int = rule.burst_count
	for n in 300:
		await physics_frame
		for index in horde.get_count():
			for kind: int in [BURNING, FROZEN]:
				if horde.status.has(index, kind):
					seen[kind] = true
	check("it burns and it freezes", seen.has(BURNING) and seen.has(FROZEN))
	check("it makes steam by itself", rule.burst_count - before >= 2, "%d bursts" % (rule.burst_count - before))


func _test_geyser() -> void:
	section("Geyser")
	await _reset()
	var inside: int = _spawn_still(SPOT)
	give(&"geyser")
	await _wait_for(func() -> bool: return _loss(inside) > 0.0, 200)
	check("without steam it hurts and leaves a small cloud", _loss(inside) > 5.0 and clouds.all.size() == 1)
	remove_abilities()
	await _reset()
	inside = _spawn_still(SPOT)
	var cloud: SteamCloud = SteamClouds.lay(self, SPOT, 2.0)
	give(&"geyser")
	var is_thrown: bool = await _wait_for(func() -> bool: return horde.bodies.has(inside, HordeBodies.Flag.FLYING), 170)
	check("in steam it throws a light enemy up", is_thrown)
	check("and spreads the cloud", cloud.radius > 3.0, "%.1f m" % cloud.radius)


func _test_jet() -> void:
	section("Pressure Jet")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"pressure_jet"))
	await _press()
	check("with no steam it makes a cloud", clouds.all.size() == 1)
	check("and is ready again soon", player.skills.get_skill(SkillSlots.Slot.PRIMARY).get_cooldown_ratio() < 0.4)
	var reaches: Array[float] = []
	for count: int in [1, 5]:
		await _reset()
		var way: Vector3 = SkillAim.get_flat_direction(player)
		var line: Array[int] = []
		for n in 10:
			line.append(_spawn_still(OPEN_GROUND + way * (2.0 + n * 2.0)))
			horde.agents.body_flags[line[n]] = 0
		for n in count:
			SteamClouds.lay(self, OPEN_GROUND - way * 4.0 + way.cross(Vector3.UP) * (n - 2) * 4.0, 1.5)
		await _press()
		await frames(15)
		check("%d cloud(s) are used up" % count, clouds.all.is_empty())
		var hurt: int = line.filter(func(index: int) -> bool: return _loss(index) > 10.0).size()
		reaches.append(hurt)
		check("it hurts who stands in its way", hurt >= 3, "%d of 10" % hurt)
	check("more clouds reach further", reaches[1] > reaches[0], "%d against %d" % [reaches[1], reaches[0]])


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"steamcaller", 1)
	check("Steamcaller carries Pressure Jet", player.classes.get_display_name() == "Steamcaller" and player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"pressure_jet")
	for tier: int in [3, 5]:
		await _reset()
		TrainingBuild.set_class(player, &"steamcaller", tier)
		var way: Vector3 = SkillAim.get_flat_direction(player)
		SteamClouds.lay(self, OPEN_GROUND - way * 3.0, 1.5)
		await _press()
		await frames(25)
		var at_end: bool = not clouds.all.is_empty() and clouds.all[0].position.distance_to(OPEN_GROUND) > 6.0
		check("tier %d: the jet leaves a cloud at its end" % tier, at_end)
		var victim: int = _spawn_still(OPEN_GROUND + way * 5.0)
		var is_frozen: bool = await _wait_for(func() -> bool: return horde.status.has(victim, FROZEN), 80)
		check("tier %d: its path %s" % [tier, "freezes" if tier == 5 else "stays bare"], is_frozen == (tier == 5) and IceSheets.find(self).find_from(&"elemental_cataclysm").is_empty() == (tier == 3))
	check("it ends as Elemental Cataclysm", player.classes.get_display_name() == "Elemental Cataclysm")
	await _reset()


func _make_hit(kind: Status.Kind) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.damage = 15.0
	hit.school = Schools.School.FIRE if kind == BURNING else Schools.School.FROST
	hit.status = kind
	hit.status_time = 3.0
	hit.status_power = 0.3
	return hit


func _has_any(index: int) -> bool:
	return horde.agents.status_flags[index] != 0


func _press() -> void:
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).make_ready()
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(30)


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


func _spawn_knight(at: Vector3) -> BigEnemy:
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	knight.position = at
	arena.add_child(knight)
	knight.get_node("AI").set_physics_process(false)
	return knight


func _loss(index: int) -> float:
	return TOUGH - horde.agents.healths[index]


func _find_nodes(type_name: String) -> Array[Node]:
	return arena.find_children("*", type_name, false, false)


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"thermal_shock")
	await clear_horde()
	await place(OPEN_GROUND)
	await frames(2)
	FirePatches.find(self).put_out_near(Vector3.ZERO, 200.0)
	IceSheets.find(self).melt_near(Vector3.ZERO, 200.0)
	await frames(60)
	clouds.all.clear()
