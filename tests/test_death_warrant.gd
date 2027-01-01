extends "res://tests/test_harness.gd"
## Tests the Death Warrant Fusion (Soul + Blade): the Condemned, the row,
## the three transformations, Pale Rider, Open Season and the class line.
## Run with: tests/run_all.sh death_warrant

const GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)

var marks: MarkRules:
	get:
		return horde.status.marks


func _run_tests() -> void:
	await _test_rule()
	await _test_tough()
	await _test_next_of_kin()
	await _test_patient_swords()
	await _test_scythe_dance()
	await _test_pale_rider()
	await _test_open_season()
	await _test_class_line()


func _test_rule() -> void:
	section("The Condemned")
	await _reset()
	for n in 8:
		_spawn_marked(GROUND + Vector3(n * 1.6 - 6.0, 0.0, -6.0))
	var plain: int = _spawn_still(GROUND + Vector3(0.0, 0.0, -4.0))
	check("one Marked enemy is Condemned", await _wait_for(func() -> bool: return marks.warrant.get_keys().size() == 1, 30))
	var foe: Foe = _get_condemned()
	horde.damage_agent(foe.get_index(), _make_hit(HitInfo.Kind.BLUNT), Vector3.FORWARD)
	check("a blow does not take its head", foe.is_alive())
	horde.damage_agent(plain, _make_hit(HitInfo.Kind.CUT), Vector3.FORWARD)
	check("a cut on somebody else does not either", horde.agents.healths[plain] > 0.0)
	var heads: Array[DeathInfo] = []
	var listener: Callable = func(death: DeathInfo) -> void: heads.append(death)
	horde.agent_killed.connect(listener)
	var gaps: Array[float] = []
	for n in 4:
		var place: Vector3 = foe.get_position()
		_cut(foe)
		check("cut %d takes the head at full health" % (n + 1), not foe.is_alive() and heads.size() == n + 1 and heads[n].cut_height == SliceRules.CUT_AT_NECK)
		await frames(3)
		foe = _get_condemned()
		gaps.append(foe.get_position().distance_to(place))
		await frames(35)
	horde.agent_killed.disconnect(listener)
	check("the blade passes on, a few steps away", gaps.min() > 2.0 and gaps.max() < 11.0, str(gaps))
	check("four in a row make cuts 20% longer", is_equal_approx(player.offense.cut_length, 1.2), "%.2f" % player.offense.cut_length)
	var count: int = marks.warrant.behead_count
	for n in 4:
		_cut(_get_condemned())
		await frames(3)
	check("two in a second at most", marks.warrant.behead_count - count <= 2, "%d" % (marks.warrant.behead_count - count))
	await frames(310)
	check("five seconds without one end the row", player.offense.cut_length == 1.0 and marks.warrant.row == 0)
	player.traits.remove(&"death_warrant")
	await frames(3)
	check("without the Fusion the rule is gone", marks.warrant == null)


func _test_tough() -> void:
	section("Heavy enemies and bosses")
	await _reset()
	var brute: int = _spawn_brute(GROUND + Vector3(0.0, 0.0, -4.0))
	marks.mark(brute, 60.0)
	check("a Brute alone is Condemned", await _wait_for(func() -> bool: return marks.warrant.is_condemned(horde.agents.serials[brute]), 30))
	var full: float = horde.agents.healths[brute]
	_cut(_get_condemned())
	await frames(3)
	var lost: float = full - horde.agents.healths[brute]
	check("the cut bites it", absf(lost - TOUGH * 0.05) < 60.0, "%.0f" % lost)
	check("and the blade leaves it", marks.warrant.get_keys().is_empty())
	await clear_horde()
	var knight: BigEnemy = await _spawn_knight(GROUND + Vector3(0.0, 0.0, -5.0))
	marks.mark_boss(knight, 60.0)
	check("so is a boss", await _wait_for(func() -> bool: return marks.warrant.is_condemned(-knight.get_instance_id()), 30))
	var before: float = knight.health.get_ratio()
	knight.take_hit(_make_hit(HitInfo.Kind.CUT), Vector3.FORWARD)
	await frames(3)
	check("which is bitten and lives", before - knight.health.get_ratio() > 0.009 and knight.is_alive(), "%.3f" % (before - knight.health.get_ratio()))
	knight.free()


func _test_next_of_kin() -> void:
	section("Next of Kin")
	await _reset()
	for n in 14:
		_spawn_marked(GROUND + Vector3(cos(n * 0.45), 0.0, sin(n * 0.45)) * 3.6)
	TrainingBuild.set_ability(player, &"cleave", 3, 0, 1, true)
	player.loadout.get_abilities()[0]._cooldown_left = 100.0
	await _wait_for(func() -> bool: return not marks.warrant.get_keys().is_empty(), 30)
	for n in 3:
		var count: int = marks.warrant.behead_count
		_cut(_get_condemned())
		await frames(25)
		check("Cleave takes the next head, and only that one (%d)" % (n + 1), marks.warrant.behead_count == count + 2, "%d" % (marks.warrant.behead_count - count))
		await frames(60)


func _test_patient_swords() -> void:
	section("Patient Swords")
	await _reset()
	TrainingBuild.set_ability(player, &"phantom_blades", 3, 0, 1, true)
	var patient: PatientSwords = player.loadout.get_abilities()[0]._patient
	var passed: Array[int] = []
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	for n in 5:
		passed.append(_spawn_still(GROUND + ahead * (3.0 + n * 1.6) + ahead.cross(Vector3.UP) * 1.3))
	Input.action_press("move_forward")
	var hangs: bool = await _wait_for(func() -> bool: return patient.count() >= 3, 180)
	Input.action_release("move_forward")
	check("swords hang over those the player passes", hangs, "%d" % patient.count())
	check("and Mark them, without a stab", marks.is_marked(passed[0]) and horde.agents.healths[passed[0]] == TOUGH)
	horde.agents.healths[passed[0]] = TOUGH * 0.2
	var foe: Foe = Foe.from_swarm(horde, passed[0])
	check("a sword drops when its enemy starts Fading", await _wait_for(func() -> bool: return not foe.is_alive(), 10) and patient.drop_count == 1)
	for n in 20:
		patient.hang(Foe.from_swarm(horde, _spawn_still(GROUND + Vector3(n * 0.7 - 7.0, 0.0, -9.0))))
	check("fifteen at most", patient.count() == PatientSwords.MOST, "%d" % patient.count())
	await frames(int(PatientSwords.TIME * 60.0) + 10)
	check("they are gone after six seconds", patient.count() == 0)
	var knight: BigEnemy = await _spawn_knight(GROUND + Vector3(0.0, 0.0, -6.0))
	patient.hang(Foe.from_boss(knight))
	knight.health.take_damage(knight.health.max_health * 0.75)
	await frames(5)
	check("a boss's sword drops too", patient.count() == 0 and knight.is_alive())
	knight.free()


func _test_scythe_dance() -> void:
	section("Scythe Dance")
	await _reset()
	for n in 16:
		_spawn_marked(GROUND + Vector3(cos(n * 0.4), 0.0, sin(n * 0.4)) * 4.0)
	TrainingBuild.set_ability(player, &"spirit_spiral", 3, 0, 0, true)
	check("a spirit beheads the Condemned", await _wait_for(func() -> bool: return marks.warrant.behead_count > 0, 400))
	for index in horde.get_count():
		horde.agents.healths[index] = horde.agents.max_healths[index] * 0.6
	check("and takes limbs", await _wait_for(_has_maimed, 400))


func _test_pale_rider() -> void:
	section("Pale Rider")
	await _reset()
	var goal: int = _spawn_marked(GROUND + Vector3(0.0, 0.0, -11.0))
	var foe: Foe = Foe.from_swarm(horde, goal)
	await _wait_for(func() -> bool: return marks.warrant.is_condemned(foe.get_key()), 30)
	var lane: Array[int] = []
	for n in 5:
		lane.append(_spawn_still(GROUND + Vector3(0.1, 0.0, -3.0 - n * 1.3)))
	give(&"pale_rider")
	for n in 3:
		player.loadout.get_abilities()[0]._cooldown_left = 0.0
		var before: float = horde.agents.healths[lane[4]]
		check("charge %d cuts everyone in between" % (n + 1), await _wait_for(func() -> bool: return horde.agents.healths[lane[4]] < before, 90))
		await frames(50)
		var clear: bool = lane.all(func(index: int) -> bool: return absf(horde.agents.positions[index].x) > 1.0)
		check("the lane is clear", clear)
		check("the Condemned is left to the player", foe.is_alive() and horde.agents.healths[foe.get_index()] == TOUGH)
		# The first lane is kept clear for a while.
		await frames(70)
		for m in lane.size():
			horde.agents.positions[lane[m]] = GROUND + Vector3(0.1, 0.0, -3.0 - m * 1.3)
		await frames(3)


func _test_open_season() -> void:
	section("Open Season")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"open_season"))
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	for n in 30:
		_spawn_still(GROUND + ahead * (4.0 + floorf(n / 6.0) * 1.2) + ahead.cross(Vector3.UP) * (n % 6 - 2.5))
	await frames(3)
	_press()
	await frames(3)
	check("with nobody Marked it Marks five", marks.warrant._season.size() == 5, "%d" % marks.warrant._season.size())
	for index in horde.get_count():
		marks.mark(index, 60.0)
	_press()
	await frames(3)
	check("else 25 are Condemned", marks.warrant._season.size() == 25, "%d" % marks.warrant._season.size())
	var count: int = marks.warrant.behead_count
	Hits.circle(self, GROUND + ahead * 7.0, 9.0, _make_hit(HitInfo.Kind.CUT))
	await frames(3)
	check("one cut takes all their heads", marks.warrant.behead_count - count >= 25, "%d" % (marks.warrant.behead_count - count))
	check("cuts are half again as long at most", is_equal_approx(player.offense.cut_length, 1.5))
	_press()
	await frames(200)
	check("after three seconds it is over", marks.warrant._season.is_empty())


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _reset()
		TrainingBuild.set_class(player, &"headtaker", tier)
		for n in 24:
			_spawn_marked(GROUND + Vector3(cos(n * 0.27), 0.0, sin(n * 0.27)) * (5.0 + n % 3))
		await frames(25)
		var wanted: int = 2 if tier >= 3 else 1
		check("tier %d: %d Condemned" % [tier, wanted], marks.warrant.get_keys().size() == wanted)
		marks.warrant.row = 9
		marks.warrant._row_left = 5.0
		_cut(_get_condemned())
		await frames(3)
		check("tier %d: the tenth condemns everyone: %s" % [tier, tier == 5], (marks.warrant._season.size() > 15) == (tier == 5), "%d" % marks.warrant._season.size())
		await frames(200)
	check("it ends as The Blade Above Every Neck", player.classes.get_display_name() == "The Blade Above Every Neck")
	check("it carries Open Season", player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"open_season")


# --- Help -------------------------------------------------------------------

func _has_maimed() -> bool:
	for index in horde.get_count():
		if horde.bodies.has(index, HordeBodies.Flag.MAIMED):
			return true
	return false


func _get_condemned() -> Foe:
	return marks.warrant.get_nearest(GROUND, 40.0)


func _cut(foe: Foe) -> void:
	if foe != null:
		foe.strike(_make_hit(HitInfo.Kind.CUT), Vector3.FORWARD)


func _make_hit(kind: HitInfo.Kind) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.kind = kind
	hit.damage = 10.0
	return hit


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


func _spawn_marked(at: Vector3) -> int:
	var index: int = _spawn_still(at)
	marks.mark(index, 60.0)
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


func _reset() -> void:
	remove_abilities()
	SpiritDance.of(player)._all.clear()
	TrainingBuild.clear_class(player)
	await clear_horde()
	player.traits.remove(&"death_warrant")
	await frames(3)
	TrainingBuild.unlock_fusion(player, &"death_warrant")
	player.traits.add(&"death_warrant")
	await place(GROUND)
