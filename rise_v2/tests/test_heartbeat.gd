extends "res://tests/test_harness.gd"
## Tests the Heartbeat Fusion (Blood + Ki): the beat, its three
## transformations, Hundred Pulse, Second Heart and the class line.
## Run with: tests/run_all.sh heartbeat

const FUSION: StringName = &"heartbeat"
const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)

var heavies: Array[int] = [0]


func _run_tests() -> void:
	await _test_rule()
	await _test_racing_fists()
	await _test_drumroll()
	await _test_double_beat()
	await _test_hundred_pulse()
	await _test_second_heart()
	await _test_class_line()


func _rule() -> HeartbeatRule:
	return HeartbeatRule.find(self)


func _test_rule() -> void:
	section("The heart beats aloud")
	await _reset()
	var near: Foe = _spawn_still(OPEN_GROUND + Vector3(2.0, 0.0, 0.0))
	var far: Foe = _spawn_still(OPEN_GROUND + Vector3(4.2, 0.0, 0.0))
	check("a beat every second and a half at full health", absf(_rule().get_gap() - 1.5) < 0.01)
	var start: int = _rule().beat_count
	await frames(60 * 6)
	check("four in six seconds", absi(_rule().beat_count - start - 4) <= 1, str(_rule().beat_count - start))
	check("it wounds who is within 3 m", horde.wounds.get_count(near.get_index()) > 0 and _lost(near) > 0.0)
	check("and nobody further out", _lost(far) == 0.0)
	health.spend(health.max_health * 0.72)
	await frames(3)
	check("a beat every half second at 30%", _rule().get_gap() < 0.56, "%.2f s" % _rule().get_gap())
	health.heal(9999.0)
	for n in 30:
		_spawn_still(OPEN_GROUND + Vector3(2.0, 0.0, 0.0).rotated(Vector3.UP, n * TAU / 30.0))
	await frames(3)
	var before: Dictionary = {}
	for index in horde.get_count():
		before[horde.agents.serials[index]] = horde.agents.healths[index]
	_rule().beat_now()
	var hurt: int = 0
	for index in horde.get_count():
		if horde.agents.healths[index] < float(before[horde.agents.serials[index]]):
			hurt += 1
	check("fifteen at most", hurt == 15, str(hurt))
	var knight: BigEnemy = _add_knight(OPEN_GROUND + Vector3(0.0, 0.0, -2.5))
	await frames(3)
	await clear_horde()
	_rule().beat_now()
	check("it reaches a boss", knight.health.get_ratio() < 1.0)


func _count_heavy(_blow_landed: HeavyBlow) -> void:
	heavies[0] += 1


func _test_racing_fists() -> void:
	section("Racing Fists")
	await _reset()
	var foe: Foe = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -1.6))
	var flurry: Ability = await _take(&"flurry", 3)
	check("Flurry has it", flurry.is_on("racing"))
	flurry.set_physics_process(false)
	KiRules.find(self).heavy_landed.connect(_count_heavy)
	for n in 3:
		# The blows drive it back.
		horde.agents.positions[foe.get_index()] = OPEN_GROUND + Vector3(0.0, 0.0, -1.2)
		await frames(3)
		flurry.set("_punches", 0)
		_rule().beat_now()
		heavies[0] = 0
		flurry.call("_activate")
		await frames(3)
		check("the punch after a beat is heavy", heavies[0] == 1, str(heavies[0]))
		_rule().claim_punch()
		flurry.set("_punches", 0)
		heavies[0] = 0
		flurry.call("_activate")
		await frames(3)
		check("the one after it is not", heavies[0] == 0, str(heavies[0]))
	KiRules.find(self).heavy_landed.disconnect(_count_heavy)


func _test_drumroll() -> void:
	section("Drumroll")
	await _reset()
	var foe: Foe = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -7.0))
	var fists: Ability = await _take(&"spirit_fists", 3)
	await _until(func() -> bool: return _find("Drumroll") != null and (_find("Drumroll") as Drumroll).waiting >= 8, 1500)
	var drum: Drumroll = _find("Drumroll")
	await frames(3)
	check("up to eight wait in a circle", drum != null and drum.waiting <= 8 and drum.waiting >= 6, str(drum.waiting))
	fists.set_physics_process(false)
	for n in 3:
		var waiting: int = drum.waiting
		_rule().beat_now()
		check("a beat sends one", drum.waiting == waiting - 1)
	await frames(90)
	check("they strike", _lost(foe) > 0.0)


func _test_double_beat() -> void:
	section("Double Beat")
	for n in 3:
		await _reset()
		var out: Foe = _spawn_still(OPEN_GROUND + Vector3(2.0, 0.0, 0.0))
		var late: Foe = _spawn_still(OPEN_GROUND + Vector3(12.0, 0.0, 0.0))
		var rite: Ability = await _take(&"blood_rite", 3)
		_rule().set_physics_process(false)
		rite.set_physics_process(false)
		rite.call("_activate")
		await frames(20)
		var first: float = _lost(out)
		check("the ring hits on its way out", first > 0.0 and _lost(late) == 0.0)
		horde.agents.positions[late.get_index()] = OPEN_GROUND + Vector3(-2.0, 0.0, 0.0)
		horde.agents.previous_positions[late.get_index()] = OPEN_GROUND + Vector3(-2.0, 0.0, 0.0)
		await frames(45)
		check("one that ran in is hit on its return", _lost(late) > 0.0)
		check("nobody is hit twice by it", absf(_lost(out) - first) < first * 0.5, "%.1f %.1f" % [first, _lost(out)])
		_rule().set_physics_process(true)


func _test_hundred_pulse() -> void:
	section("Hundred Pulse")
	await _reset()
	var close: Foe = _spawn_still(OPEN_GROUND + Vector3(0.6, 0.0, 0.0))
	var middle: Foe = _spawn_still(OPEN_GROUND + Vector3(4.2, 0.0, 0.0))
	var edge: Foe = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -7.7))
	var pulse: Ability = await _take(&"hundred_pulse", 0)
	_rule().set_physics_process(false)
	pulse.set_physics_process(false)
	var foes: Array[Foe] = [close, middle, edge]
	var spots: Array[Vector3] = [close.get_position(), middle.get_position(), edge.get_position()]
	for n in 3:
		# The beats push them outward.
		for m in 3:
			horde.agents.positions[foes[m].get_index()] = spots[m]
		await frames(3)
		var before: Array[float] = [_lost(close), _lost(middle), _lost(edge)]
		pulse.call("_activate")
		for step in 45:
			pulse._physics_process(1.0 / 60.0)
			pulse.set("_cooldown_left", 5.0)
			await physics_frame
		var got: Array[float] = [_lost(close) - before[0], _lost(middle) - before[1], _lost(edge) - before[2]]
		check("the closer, the more", got[0] > got[1] and got[1] > got[2] * 1.5 and got[2] > 0.0, "%.0f %.0f %.0f" % [got[0], got[1], got[2]])
	_rule().set_physics_process(true)


func _test_second_heart() -> void:
	section("Second Heart")
	await _reset()
	TrainingBuild.set_class(player, &"crimson_fist", 0)
	var brute: Foe = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -5.5), 1)
	var beside: Foe = _spawn_still(OPEN_GROUND + Vector3(1.8, 0.0, -6.0))
	var between: Foe = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -2.75))
	await _press()
	await frames(2)
	check("the toughest is punched", _lost(brute) > 0.0)
	check("it has a second heart", is_instance_valid(_rule().second) and _rule().second.foe.get_key() == brute.get_key())
	var before: Array[float] = [_lost(beside), _lost(between)]
	_rule().beat_now()
	check("both hearts beat: one beside it is hurt", _lost(beside) > before[0])
	check("one between is hit twice", _lost(between) - before[1] > (_lost(beside) - before[0]) * 1.6, "%.1f to %.1f" % [_lost(between) - before[1], _lost(beside) - before[0]])
	await _until(func() -> bool: return not is_instance_valid(_rule().second), 500)
	check("it ends after its time", not is_instance_valid(_rule().second))
	var knight: BigEnemy = _add_knight(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
	for n in 3:
		await frames(3)
		await _press()
		check("a boss can have it, press %d" % (n + 1), is_instance_valid(_rule().second) and _rule().second.foe.get_boss() == knight)
	knight.free()
	await frames(5)
	check("it hangs on where its bearer fell", is_instance_valid(_rule().second))


func _test_class_line() -> void:
	section("The class line")
	await _reset()
	TrainingBuild.set_class(player, &"crimson_fist", 5)
	check("the names", player.traits.has(&"passed_on") and player.traits.has(&"last_heartbeat"))
	var brute: Foe = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -4.0), 1)
	var next: Foe = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -8.0), 1)
	await _press()
	await frames(3)
	var end: HitInfo = HitInfo.new()
	end.damage = TOUGH * 9.0
	for foe: Foe in [brute, next]:
		if _rule().second.foe.get_key() == foe.get_key():
			foe.strike(end, Vector3.ZERO)
			break
	var other: Foe = next if next.is_alive() else brute
	await frames(30)
	check("Passed On: it leaps into the next", _rule().second.foe.get_key() == other.get_key())
	horde.wounds.open(other.get_index(), 3)
	var wounded: float = _lost(other)
	_rule().second.time_left = 0.05
	_rule().set_physics_process(false)
	await frames(30)
	check("The Last Heartbeat bursts the wounds", _lost(other) > wounded + 20.0 and horde.wounds.get_count(other.get_index()) <= 1, "%.0f more, %d left" % [_lost(other) - wounded, horde.wounds.get_count(other.get_index())])
	_rule().set_physics_process(true)


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	await clear_horde()
	for enemy in Hits.get_big_enemies(player):
		enemy.free()
	await frames(30)
	health.heal(9999.0)
	TrainingBuild.unlock_fusion(player, FUSION)
	await place(OPEN_GROUND)
	await frames(6)


## Waits until the swarm knows whoever was just added.
func _take(id: StringName, tier: int) -> Ability:
	await frames(3)
	return TrainingBuild.set_ability(player, id, tier, 0, 0, true)


func _press() -> void:
	await frames(3)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.make_ready()
	skill.press()


func _foe(index: int) -> Foe:
	return Foe.from_swarm(horde, index)


func _lost(foe: Foe) -> float:
	return TOUGH * (1.0 - foe.get_health_share())


func _find(kind: String) -> Node:
	for node in arena.find_children("*", kind, true, false):
		if not node.is_queued_for_deletion():
			return node
	return null


func _spawn_still(at: Vector3, type: int = 0) -> Foe:
	horde.spawn(type, at)
	var index: int = horde.get_count() - 1
	horde.agents.speeds[index] = 0.0
	horde.agents.healths[index] = TOUGH
	horde.agents.max_healths[index] = TOUGH
	return _foe(index)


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


## A heavy blow of the player's own, straight ahead.
func _blow(foes: Array[Foe], way: Vector3) -> void:
	var ki: KiRules = KiRules.find(self)
	var hit: HitInfo = ki.make_hit(&"test", 1.0)
	ki.open_blow(hit, player.global_position, way)
	for foe in foes:
		foe.strike(hit, way)
