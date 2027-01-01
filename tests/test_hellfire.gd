extends "res://tests/test_harness.gd"
## Tests the Hellfire Fusion (Fire + Blood): fire along blood, the three
## transformations, Blood Sun, Hellmouth and the class line.
## Run with: tests/run_all.sh hellfire

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const SPOT: Vector3 = Vector3(0.0, 0.0, -5.0)
const BURNING: int = Status.Kind.BURNING

var rule: HellfireRule:
	get:
		return HellfireRule.find(self)


func _run_tests() -> void:
	await _test_fuse()
	await _test_what_lights_it()
	await _test_trail()
	await _test_fireball()
	await _test_nova()
	await _test_inferno()
	await _test_blood_sun()
	await _test_hellmouth()
	await _test_class_line()


func _test_fuse() -> void:
	section("Fire runs along blood")
	await _reset()
	_spill_line(SPOT, 12.0)
	var far: int = _spawn_still(SPOT + Vector3(11.0, 0.0, 0.0))
	horde.wounds.open(far, 5, 20.0)
	var dry: int = _spawn_still(SPOT + Vector3(6.0, 0.0, 4.0))
	horde.wounds.open(dry, 5, 20.0)
	await frames(2)
	var cells: int = SpilledBlood.of(self).get_count()
	HellfireRule.touch(self, SPOT, 0.6)
	await frames(15)
	check("it takes time to get there", horde.agents.wounds[far] == 5)
	await frames(75)
	check("it bursts the wounds of whom it reaches", horde.agents.wounds[far] == 0 and _loss(far) > 80.0, "%.0f damage" % _loss(far))
	check("and sets them burning", horde.status.has(far, BURNING))
	check("who stands beside the trail is spared", horde.agents.wounds[dry] == 5 and not horde.status.has(dry, BURNING))
	check("the blood is used up", SpilledBlood.of(self).get_count() < cells / 2 + 12, "%d of %d cells" % [SpilledBlood.of(self).get_count(), cells])
	await frames(120)
	SpilledBlood.of(self).drink(Vector3.ZERO, 200.0)
	var lit: int = rule.lit_count
	HellfireRule.touch(self, SPOT, 3.0)
	await frames(20)
	check("each stretch burns once", rule.lit_count == lit)

	var knight: BigEnemy = _add_boss(SPOT + Vector3(8.0, 0.0, 0.0))
	horde.wounds.open_boss(knight, 6, 20.0)
	_spill_line(SPOT, 8.0)
	HellfireRule.touch(self, SPOT, 0.6)
	await frames(70)
	check("it reaches a boss", knight.status.wounds == 0 and knight.is_alive())
	knight.free()


func _test_what_lights_it() -> void:
	section("What lights blood")
	await _reset()
	_spill_line(SPOT, 5.0)
	var before: int = rule.lit_count
	Hits.circle(self, SPOT, 1.0, _make_hit(Schools.School.BLADE))
	await frames(5)
	check("a cut does not", rule.lit_count == before)
	Hits.circle(self, SPOT, 1.0, _make_hit(Schools.School.FIRE))
	await frames(5)
	check("a fire hit does", rule.lit_count > before)
	await _reset()
	_spill_line(SPOT, 5.0)
	before = rule.lit_count
	FirePatches.light(self, SPOT, 1.0, 1.0, _make_hit(Schools.School.FIRE))
	await frames(12)
	check("burning floor does", rule.lit_count > before)
	await _reset()
	_spill_line(SPOT, 5.0)
	var walker: int = _spawn_still(SPOT)
	horde.status.apply(walker, BURNING, 5.0, 1.0)
	before = rule.lit_count
	await frames(20)
	check("a burning enemy on its feet does not", rule.lit_count == before)
	horde.agents.healths[walker] = 0.1
	await frames(40)
	check("one that dies does", rule.lit_count > before)


## A wounded enemy walks to the player and leaves a trail without gaps.
func _test_trail() -> void:
	section("The trail")
	await _reset()
	horde.wounds.open(spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -15.0)), 6, 20.0)
	await frames(190)
	var before: int = rule.burst_count
	HellfireRule.touch(self, OPEN_GROUND + Vector3(0.0, 0.0, -13.0), 2.0)
	await frames(120)
	check("fire catches up with the enemy that bled it", rule.burst_count > before)


func _test_fireball() -> void:
	section("Hellfire Fireball")
	await _reset()
	for n in 8:
		_spawn_still(SPOT + Vector3.FORWARD.rotated(Vector3.UP, n) * 3.0)
	_spawn_still(SPOT)
	TrainingBuild.set_ability(player, &"fireball", 3, 1, 1, true)
	check("it throws spokes", player.loadout.get_abilities()[0].is_on("spokes"))
	var most: int = 0
	var wounded: int = 0
	for n in 100:
		await physics_frame
		most = maxi(most, SpilledBlood.of(self).get_count() + rule.fires.size())
		wounded = maxi(wounded, _count_wounded())
	check("they wet the floor", most > 25, "%d cells" % most)
	check("and wound who they splash", wounded > 0, "%d" % wounded)


func _test_nova() -> void:
	section("Bloodflame Nova")
	await _reset()
	TrainingBuild.set_ability(player, &"fire_ring", 3, 0, 1, true)
	spawn_ring(8, OPEN_GROUND, 2.5)
	horde.wounds.open(_spawn_still(OPEN_GROUND + Vector3(2.8, 0.0, 0.0)), 4, 20.0)
	var before: int = rule.lit_count
	await frames(90)
	check("the dead spill burning blood", rule.lit_count > before + 20, "%d cells" % (rule.lit_count - before))
	check("which sets off the wounds beside it", rule.burst_count > 0)


func _test_inferno() -> void:
	section("Crimson Inferno")
	await _reset()
	TrainingBuild.set_ability(player, &"burning_ground", 3, 0, 1, true)
	health.invulnerable = false
	health.take_damage(60.0)
	health.invulnerable = true
	var before: float = health.get_current_health()
	spawn_ring(10, SPOT, 1.2)
	await frames(200)
	check("the dead heal the player", health.get_current_health() > before + 3.0, "%.1f health" % (health.get_current_health() - before))
	health.heal(1000.0)


func _test_blood_sun() -> void:
	section("Blood Sun")
	for is_wet: bool in [false, true]:
		await _reset()
		for n in 9:
			_spawn_still(SPOT + Vector3(n % 3, 0.0, n / 3) * 1.5)
		if is_wet:
			SpilledBlood.of(self).spill(SPOT, 5.0)
		give(&"blood_sun")
		var most: float = 0.0
		var drops: int = 0
		var before: float = player.damage_log.get_amount(&"blood_sun")
		for n in 420:
			await physics_frame
			for sun in _find_nodes("HangingBloodSun"):
				most = maxf(most, (sun as HangingBloodSun).held)
			drops = maxi(drops, BloodRain.of(self).get_count())
		var dealt: float = player.damage_log.get_amount(&"blood_sun") - before
		check("%s: it fills and rains fire" % ("with blood" if is_wet else "alone"), drops > 3 and dealt > 50.0, "held %.0f, %d drops, %.0f damage" % [most, drops, dealt])


func _test_hellmouth() -> void:
	section("Hellmouth")
	var damages: Array[float] = []
	var sizes: Array[float] = []
	for is_wet: bool in [false, true]:
		await _reset()
		player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"hellmouth"))
		var aim: Vector3 = SkillAim.get_ground_point(player, 20.0)
		var body: int = _spawn_still(aim)
		var far: int = _spawn_still(aim + Vector3(6.0, 0.0, 0.0))
		if is_wet:
			SpilledBlood.of(self).spill(aim, 9.0)
		player.skills.get_skill(SkillSlots.Slot.PRIMARY).make_ready()
		player.skills.press(SkillSlots.Slot.PRIMARY)
		var size: float = 0.0
		var nearest: float = 100.0
		for n in 100:
			await physics_frame
			nearest = minf(nearest, horde.get_agent_position(far).distance_to(aim))
			for maw in _find_nodes("HellMaw"):
				size = maxf(size, (maw as HellMaw).size_reached)
		sizes.append(size)
		damages.append(_loss(body))
		check("%s the enemy 6 m away is %s" % (["on blood", "carried in"] if is_wet else ["on dry floor", "left alone"]), (nearest < 2.5) == is_wet, "%.1f m" % nearest)
	check("without blood a small eruption", is_equal_approx(sizes[0], 1.0) and damages[0] > 20.0, "%.0f damage" % damages[0])
	check("with blood three times the size", sizes[1] > 2.8 and damages[1] > damages[0] * 2.0, "size %.1f, %.0f damage" % [sizes[1], damages[1]])


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"hellfire_mage", 3)
	check("Crimson Warlock carries Hellmouth", player.classes.get_display_name() == "Crimson Warlock" and player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"hellmouth")
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).make_ready()
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(75)
	var wet: int = SpilledBlood.of(self).get_count()
	await frames(150)
	check("the blood rains back", SpilledBlood.of(self).get_count() > wet + 15, "%d cells" % SpilledBlood.of(self).get_count())
	await _reset()
	for tier: int in [4, 5]:
		await _reset()
		TrainingBuild.set_class(player, &"hellfire_mage", tier)
		await frames(3)
		for n in 5:
			horde.wounds.open(_spawn_still(SPOT + Vector3(n * 4.0 - 8.0, 0.0, -2.0)), 4, 20.0)
		SpilledBlood.of(self).spill(SPOT + Vector3(-8.0, 0.0, -2.0), 0.8)
		HellfireRule.touch(self, SPOT + Vector3(-8.0, 0.0, -2.0), 1.0)
		await frames(170)
		var left: int = _count_wounded()
		check("the fire %s" % ("leaps from one to the next" if tier == 5 else "needs a trail before that"), left == 0 if tier == 5 else left >= 3, "%d left" % left)
	check("it ends as the Sovereign", player.classes.get_display_name() == "Sovereign of the Burning Blood")
	await _reset()


func _spill_line(from: Vector3, length: float) -> void:
	for n in int(length / 0.5) + 1:
		SpilledBlood.of(self).spill(from + Vector3(n * 0.5, 0.0, 0.0), 0.0)


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _loss(index: int) -> float:
	return TOUGH - horde.agents.healths[index]


func _count_wounded() -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(horde.agents.wounds[index] > 0)
	return count


func _find_nodes(type_name: String) -> Array[Node]:
	return arena.find_children("*", type_name, false, false)


func _make_hit(school: int) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.school = school
	hit.damage = 1.0
	hit.source = &"test"
	return hit


func _add_boss(at: Vector3) -> BigEnemy:
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	knight.position = at
	arena.add_child(knight)
	knight.get_node("AI").set_physics_process(false)
	return knight


## An empty arena without blood or fire, and a player with nothing but the
## Fusion.
func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"hellfire")
	await clear_horde()
	await place(OPEN_GROUND)
	FirePatches.find(self).put_out_near(Vector3.ZERO, 200.0)
	await frames(100)
	SpilledBlood.of(self).drink(Vector3.ZERO, 200.0)
	await frames(5)
