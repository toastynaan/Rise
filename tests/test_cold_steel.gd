extends "res://tests/test_harness.gd"
## Tests the Cold Steel Fusion (Frost + Blade): veins, white enemies, Brittle
## enemies, the three transformations, Pendulum, The Long Silence and the
## class line.
## Run with: tests/run_all.sh cold_steel

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const SPOT: Vector3 = Vector3(0.0, 0.0, -3.0)
const CHILLED: int = Status.Kind.CHILLED
const FROZEN: int = Status.Kind.FROZEN

var ice: IceRules:
	get:
		return horde.status.ice


func _run_tests() -> void:
	await _test_veins()
	await _test_limit()
	await _test_tough()
	await _test_icicles()
	await _test_axe()
	await _test_row()
	await _test_pendulum()
	await _test_silence()
	await _test_class_line()


func _test_veins() -> void:
	section("White veins")
	await _reset()
	var warm: int = _spawn_still(SPOT + Vector3(4.0, 0.0, 0.0))
	var cold: int = _spawn_still(SPOT)
	ice.chill(cold, 1.0, 0.4)
	for index: int in [warm, cold]:
		horde.damage_agent(index, _make_cut(), Vector3.FORWARD)
	check("a cut lets the cold into a Chilled enemy only", ice.steel.is_veined(cold) and not ice.steel.is_veined(warm))
	await frames(60)
	check("the veins show on its body", horde.agents.ice_looks[cold] >> IceRules.CRACK_SHIFT & 7 > 0)
	check("it is not Frozen yet", not ice.is_frozen(cold))
	var is_white: bool = await _wait_for(func() -> bool: return ice.steel.is_white(cold), 90)
	check("two seconds later it is Frozen and white", is_white and ice.is_frozen(cold))
	var blunt: HitInfo = _make_cut()
	blunt.kind = HitInfo.Kind.BLUNT
	horde.damage_agent(cold, blunt, Vector3.FORWARD)
	check("a blow does not kill it", horde.agents.healths[cold] > 0.0)
	horde.damage_agent(cold, _make_cut(), Vector3.FORWARD)
	check("the next cut does", horde.agents.healths[cold] <= 0.0 and ice.steel.kill_count == 1)

	await _reset()
	cold = _spawn_still(SPOT)
	ice.freeze(cold, 0.2)
	await frames(20)
	ice.chill(cold, 1.0, 0.4)
	horde.damage_agent(cold, _make_cut(), Vector3.FORWARD)
	await frames(140)
	check("an enemy that has just thawed waits for its freeze", not ice.is_frozen(cold))
	check("and then freezes", await _wait_for(func() -> bool: return ice.is_frozen(cold), 150))


func _test_limit() -> void:
	section("Eight a second")
	await _reset()
	for n in 20:
		var index: int = _spawn_still(SPOT + Vector3(n * 0.3 - 3.0, 0.0, 0.0))
		ice.freeze(index, 3.0)
		ice.steel.whiten(index)
	await frames(2)
	Hits.circle(self, SPOT, 5.0, _make_cut())
	check("one blow kills eight at most", ice.steel.kill_count == 8, "%d" % ice.steel.kill_count)
	await frames(8)
	Hits.circle(self, SPOT, 5.0, _make_cut())
	check("the next has to wait", ice.steel.kill_count <= 9, "%d" % ice.steel.kill_count)


func _test_tough() -> void:
	section("Tough enemies")
	var stored: Array[float] = []
	for has_fusion: bool in [false, true]:
		await _reset()
		if not has_fusion:
			player.traits.remove(&"cold_steel")
			await frames(2)
		var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
		knight.position = SPOT
		arena.add_child(knight)
		knight.get_node("AI").set_physics_process(false)
		await frames(2)
		ice.freeze_boss(knight, 4.0)
		knight.openings = 15
		knight.take_hit(_make_cut(), Vector3.FORWARD)
		stored.append(ice.get_boss_ice(knight).stored)
		knight.free()
	check("a cut on the open side counts twice in a boss's ice", stored[0] > 0.0 and is_equal_approx(stored[1], stored[0] * 2.0), "%.1f against %.1f" % [stored[1], stored[0]])
	await _reset()
	var brute: int = _spawn_brute(SPOT)
	ice.freeze(brute, 4.0)
	horde.agents.openings[brute] = 15
	horde.damage_agent(brute, _make_cut(), Vector3.FORWARD)
	var coat: BrittleIce = ice.get_ice(brute)
	check("and in a Brute's, which is not killed", horde.agents.healths[brute] > 0.0 and is_equal_approx(coat.stored, 15.0 * coat.share * 2.0), "%.1f stored" % coat.stored)


func _test_icicles() -> void:
	section("Icicle Swords")
	await _reset()
	TrainingBuild.set_ability(player, &"phantom_blades", 3, 0, 0, true)
	await frames(3)
	var ability: Ability = player.loadout.get_abilities()[0]
	var victim: int = _spawn_still(SPOT)
	var serial: int = horde.agents.serials[victim]
	ability._on_passed(SPOT)
	await frames(30)
	var stuck: StuckSwords = ability._stuck
	check("the sword stays in its enemy", stuck.get_count() == 1 and ice.is_chilled(victim), "%d swords, %.0f damage" % [stuck.get_count(), _loss(victim)])
	check("its cut let the cold in", ice.steel.is_veined(victim))
	var before: float = _loss(victim)
	check("passing again pulls it out", ability._pull_out(serial) and stuck.get_count() == 0)
	check("which is another cut", _loss(victim) > before)
	check("a third pass comes too soon", ability._pull_out(serial) and stuck.get_count() == 0)
	await _reset()
	TrainingBuild.set_ability(player, &"phantom_blades", 3, 0, 0, true)
	await frames(3)
	stuck = player.loadout.get_abilities()[0]._stuck
	for n in 15:
		stuck.put(Foe.from_swarm(horde, _spawn_still(SPOT + Vector3(n - 7.0, 0.0, 0.0))), Vector3.FORWARD)
	check("twelve at most", stuck.get_count() == StuckSwords.MOST)
	await frames(190)
	check("they melt after three seconds", stuck.get_count() == 0)


func _test_axe() -> void:
	section("Frozen Axe")
	await _reset()
	var tough: int = _spawn_still(OPEN_GROUND + Vector3(3.0, 0.0, 0.0))
	var frozen: int = _spawn_still(OPEN_GROUND + Vector3(-4.0, 0.0, 0.0))
	horde.agents.healths[frozen] = TOUGH * 0.5
	ice.freeze(frozen, 5.0)
	TrainingBuild.set_ability(player, &"cleave", 3, 0, 0, true)
	var is_struck: bool = await _wait_for(func() -> bool: return _loss(frozen) > TOUGH * 0.5, 240)
	check("it strikes a Frozen enemy before a tougher one", is_struck and _loss(tough) == 0.0)
	remove_abilities()
	var guest: int = _spawn_still(OPEN_GROUND + Vector3(-4.0, 0.0, 0.6))
	await frames(40)
	check("the axe stays and cuts who touches it", _loss(guest) > 0.0 and ice.is_chilled(guest), "%.0f damage" % _loss(guest))
	await frames(200)
	check("then it melts", get_tree().get_nodes_in_group(&"stuck_axes").is_empty())


func _test_row() -> void:
	section("Row of Swords")
	await _reset()
	_spawn_still(SPOT)
	TrainingBuild.set_ability(player, &"glacier_breaker", 3, 0, 0, true)
	await _wait_for(func() -> bool: return not arena.find_children("*", "IceRow", false, false).is_empty(), 200)
	await frames(30)
	remove_abilities()
	await clear_horde()
	await frames(60)
	var guest: int = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
	await frames(40)
	check("the blades stand, cut and Chill", _loss(guest) > 0.0 and ice.is_chilled(guest), "%.0f damage" % _loss(guest))
	check("and let the cold in", ice.steel.is_veined(guest))


func _test_pendulum() -> void:
	section("Pendulum")
	await _reset()
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var line: Array[int] = []
	for n in 7:
		line.append(_spawn_still(OPEN_GROUND + ahead * 6.0 + ahead.cross(Vector3.UP) * (n * 1.4 - 4.2)))
	give(&"pendulum")
	var is_cut: bool = await _wait_for(func() -> bool: return line.all(func(index: int) -> bool: return _loss(index) > 0.0), 800)
	check("the first swing cuts and Chills them all", is_cut and line.all(ice.is_chilled))
	var is_dead: bool = await _wait_for(func() -> bool: return horde.get_count() == 0, 240)
	check("the second kills them white", is_dead and ice.steel.kill_count == 7, "%d killed, %d left" % [ice.steel.kill_count, horde.get_count()])


func _test_silence() -> void:
	section("The Long Silence")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"the_long_silence"))
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var weak: int = _spawn_still(OPEN_GROUND + ahead * 5.0)
	horde.agents.healths[weak] = TOUGH * 0.5
	var weak_serial: int = horde.agents.serials[weak]
	var whole: int = horde.agents.serials[_spawn_still(OPEN_GROUND + ahead * 12.0)]
	var behind: int = horde.agents.serials[_spawn_still(OPEN_GROUND - ahead * 3.0)]
	var brute: int = _spawn_brute(OPEN_GROUND + ahead * 7.0 + ahead.cross(Vector3.UP) * 3.0)
	var brute_serial: int = horde.agents.serials[brute]
	_press()
	await frames(40)
	check("for a second nothing happens", horde.get_count() == 4 and ice.count_frozen() == 0)
	await frames(40)
	check("then the weak fall", horde.agents.find(weak_serial) == -1 and horde.get_count() == 3)
	check("the others are Frozen", ice.is_frozen(horde.agents.find(whole)))
	brute = horde.agents.find(brute_serial)
	check("a tough one takes a heavy cut and turns Brittle", ice.is_brittle(brute) and _loss(brute) > 70.0, "%.0f damage" % _loss(brute))
	check("nobody behind is touched", _loss(horde.agents.find(behind)) == 0.0)


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"frostblade", 1)
	check("Frostblade carries The Long Silence", player.classes.get_display_name() == "Frostblade" and player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"the_long_silence")
	for tier: int in [1, 3, 5]:
		await _reset()
		TrainingBuild.set_class(player, &"frostblade", tier)
		var ahead: Vector3 = SkillAim.get_flat_direction(player)
		var front: int = _spawn_still(OPEN_GROUND + ahead * 5.0)
		var back: int = _spawn_still(OPEN_GROUND - ahead * 5.0)
		_press()
		await frames(80)
		check("tier %d: the Frozen are %s" % [tier, "white" if tier >= 3 else "not white"], ice.is_frozen(front) and ice.steel.is_white(front) == (tier >= 3))
		check("tier %d: behind the player it %s" % [tier, "strikes too" if tier == 5 else "does nothing"], ice.is_frozen(back) == (tier == 5))
		if tier == 5:
			check("it returns and kills them white", await _wait_for(func() -> bool: return horde.get_count() == 0, 200))
	check("it ends as The Last Winter", player.classes.get_display_name() == "The Last Winter")
	await _reset()


func _make_cut() -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.kind = HitInfo.Kind.CUT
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


func _spawn_brute(at: Vector3) -> int:
	horde.spawn(1, at)
	var index: int = horde.get_count() - 1
	horde.agents.healths[index] = TOUGH
	horde.agents.max_healths[index] = TOUGH
	horde.agents.speeds[index] = 0.0
	return index


func _loss(index: int) -> float:
	return TOUGH - horde.agents.healths[index]


func _reset() -> void:
	remove_abilities()
	for left_over in arena.find_children("*", "PendulumBlade", false, false) + arena.find_children("*", "IceRow", false, false) + arena.find_children("*", "SilentCut", false, false):
		left_over.queue_free()
	TrainingBuild.clear_class(player)
	TrainingBuild.unlock_fusion(player, &"cold_steel")
	player.traits.add(&"cold_steel")
	# An enemy made in this tick is not found by a blow until the next.
	await frames(2)
	await clear_horde()
	await place(OPEN_GROUND)
	await frames(75)
	ice.steel.kill_count = 0
