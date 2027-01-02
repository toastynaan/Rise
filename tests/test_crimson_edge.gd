extends "res://tests/test_harness.gd"
## Tests the Crimson Edge Fusion (Blood + Blade): needles, the three
## transformations, Guillotine, Red Draw and the class line.
## Run with: tests/run_all.sh crimson_edge

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const AHEAD: Vector3 = Vector3(0.0, 0.0, -1.0)


func _run_tests() -> void:
	await _test_needles()
	await _test_red_crescent()
	await _test_blood_blades()
	await _test_thousand_needles()
	await _test_guillotine()
	await _test_red_draw()
	await _test_class_line()


func _test_needles() -> void:
	section("Needles")
	await _reset()
	var needles: BloodNeedles = BloodNeedles.of(self)
	for n in 3:
		spawn_tough(OPEN_GROUND + Vector3(n * 2.0 - 2.0, 0.0, -8.0))
	_kill(OPEN_GROUND + Vector3(0.0, 0.0, -5.0), HitInfo.Kind.CUT)
	check("a cut that kills throws needles", needles.get_count() == 2, "%d" % needles.get_count())
	await frames(75)
	check("they fly at the next enemies and wound them", _count_wounded() == 2 and needles.get_count() == 0, "%d wounded" % _count_wounded())
	await _reset()
	_kill(OPEN_GROUND + Vector3(0.0, 0.0, -5.0), HitInfo.Kind.BLUNT)
	check("a blunt kill throws none", needles.get_count() == 0)
	for n in 30:
		_kill(OPEN_GROUND + Vector3(n * 0.3, 0.0, -5.0), HitInfo.Kind.CUT)
	check("at most forty at once", needles.get_count() == 40, "%d" % needles.get_count())
	for n in 30:
		horde.spawn(0, OPEN_GROUND + Vector3(n * 0.3, 0.0, -8.0))
		horde.agents.healths[horde.get_count() - 1] = 0.5
	var most: int = 0
	var alive: int = horde.get_count()
	for n in 120:
		await physics_frame
		if n > 60:
			most = maxi(most, needles.get_count())
	check("the enemies needles kill throw none", horde.get_count() < alive and most < 20, "%d left, %d needles" % [horde.get_count(), most])


func _test_red_crescent() -> void:
	section("Red Crescent")
	await _reset()
	for n in 6:
		spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -3.0 - n))
	_take(&"severing_slash", 3)
	var widest: float = 0.0
	var first: float = 0.0
	for n in 90:
		await physics_frame
		for node in arena.get_children():
			if node is SlashWave:
				first = (node as SlashWave).get("_first_width")
				widest = maxf(widest, (node as SlashWave).half_width)
	check("the wave widens with each body", widest > first + 0.6, "%.1f to %.1f m" % [first, widest])


func _test_blood_blades() -> void:
	section("Blood Blades")
	await _reset()
	_take(&"blade_orbit", 3)
	var orbit: Ability = player.loadout.get_abilities()[0]
	var blood: BloodBlades = orbit.get("_blood")
	spawn_ring(16, OPEN_GROUND, 2.0)
	var most: int = 0
	for n in 120:
		await physics_frame
		most = maxi(most, blood.get_count())
	check("kills add blades, six at most", most > 0 and most <= BloodBlades.MOST, "%d" % most)
	await clear_horde()
	var tough: int = spawn_tough(OPEN_GROUND + Vector3(1.0, 0.0, 0.0))
	# Three that are spread out. Three next to one another may not pass in time.
	blood.clear()
	for n in 3:
		blood.add()
	await frames(60)
	check("they open wounds", horde.agents.wounds[tough] > 0)
	horde.agents.positions[tough] = Vector3(0.0, 0.0, -14.0)
	await frames(320)
	check("they last five seconds", blood.get_count() == 0, "%d" % blood.get_count())


func _test_thousand_needles() -> void:
	section("Thousand Needles")
	await _reset()
	for n in 10:
		spawn_tough(OPEN_GROUND + Vector3(-5.0 + n, 0.0, -9.0))
	_take(&"blood_spear", 3)
	var most: int = 0
	for n in 100:
		await physics_frame
		most = maxi(most, BloodNeedles.of(self).get_count())
	check("the lance bursts into needles", most >= 8, "%d" % most)
	check("which wound others", _count_wounded() > 3, "%d wounded" % _count_wounded())


func _test_guillotine() -> void:
	section("Guillotine")
	var damages: Array[float] = []
	var widths: Array[float] = []
	for is_wet: bool in [false, true]:
		await _reset()
		SpilledBlood.of(self).drink(Vector3.ZERO, 200.0)
		var tough: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -6.0))
		if is_wet:
			SpilledBlood.of(self).spill(horde.agents.positions[tough], 5.0)
		give(&"guillotine", 0, 0, 0)
		var width: float = 0.0
		for n in 110:
			await physics_frame
			for node in arena.get_children():
				if node is FallingGuillotine:
					width = (node as FallingGuillotine).width
		widths.append(width)
		damages.append(TOUGH - horde.agents.healths[0])
		remove_abilities()
	check("it falls on the toughest without any blood", damages[0] > 0.0, "%.0f damage, %.1f m" % [damages[0], widths[0]])
	check("blood makes the blade bigger and stronger", widths[1] > widths[0] * 2.0 and damages[1] > damages[0] * 1.8, "%.0f damage, %.1f m" % [damages[1], widths[1]])
	await _reset()
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	knight.position = OPEN_GROUND + Vector3(0.0, 0.0, -7.0)
	arena.add_child(knight)
	give(&"guillotine", 0, 0, 0)
	await frames(110)
	check("it reaches a boss and opens its armor", knight.health.get_ratio() < 1.0 and knight.openings != 0)
	knight.free()


func _test_red_draw() -> void:
	section("Red Draw")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"red_draw"))
	var facing: Vector3 = player.get_facing_direction()
	var near: int = _spawn_still(OPEN_GROUND + facing * 5.0)
	var far: int = _spawn_still(OPEN_GROUND + facing * 13.0)
	var behind: int = _spawn_still(OPEN_GROUND - facing * 4.0)
	await _draw(0)
	check("6 m with no needles", _is_hurt(near) and not _is_hurt(far))
	check("not behind the player", not _is_hurt(behind))
	var used: int = await _draw(40)
	check("needles gather on the blade", used >= 38, "%d" % used)
	check("and make it reach far", _is_hurt(far))
	check("afterwards they fly again", BloodNeedles.of(self).get_count() == 0)


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"crimson_duelist", 5)
	check("the class carries Red Draw", player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"red_draw")
	check("it ends as The Red Severance", player.classes.get_display_name() == "The Red Severance")
	SpilledBlood.of(self).spill(OPEN_GROUND, 4.0)
	var facing: Vector3 = player.get_facing_direction()
	var behind: int = _spawn_still(OPEN_GROUND - facing * 5.0)
	var used: int = await _draw(0)
	check("Standing Blood rises onto the blade", used >= 15, "%d" % used)
	check("the cut goes all the way round and takes a leg", _is_hurt(behind) and horde.bodies.has(behind, HordeBodies.Flag.FELLED))
	await _reset()


## Uses the skill, with needles in the air. Returns how many it swept with.
func _draw(needles: int) -> int:
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()
	BloodNeedles.of(self).throw(player.global_position + Vector3.UP, needles, CrimsonEdgeRule.make_needle_hit(player, 1.0, &"test"))
	var used: int = 0
	for n in 145:
		await physics_frame
		var blade: Variant = skill.get("_blade")
		if is_instance_valid(blade):
			used = maxi(used, (blade as RedDrawBlade).needles_used)
	return used


func _take(id: StringName, tier: int) -> void:
	TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _is_hurt(index: int) -> bool:
	return horde.agents.healths[index] < TOUGH


func _kill(at: Vector3, kind: HitInfo.Kind) -> void:
	horde.spawn(0, at)
	var hit: HitInfo = HitInfo.new()
	hit.kind = kind
	hit.damage = 1000.0
	horde.damage_agent(horde.get_count() - 1, hit, AHEAD)


func _count_wounded() -> int:
	var count: int = 0
	for index in horde.get_count():
		count += int(horde.agents.wounds[index] > 0)
	return count


## An empty arena, and a player with nothing but the Fusion.
func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"crimson_edge")
	await clear_horde()
	await place(OPEN_GROUND)
	await frames(60)
