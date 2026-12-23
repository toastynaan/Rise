extends "res://tests/aegis_guard_harness.gd"
## Tests the Deathwatch Fusion (Necromancy + Aegis): shield-bearers and what
## they catch, Verdict of the Fallen, Mausoleum, Sworn Knife, Sarcophagus, Break
## the Oath and the Tomb Templar line.
## Run with: tests/run_all.sh deathwatch

var rule: DeathwatchRule:
	get:
		return DeathwatchRule.of(player)


func _run_tests() -> void:
	_listen()
	await _wait_for(func() -> bool: return army.player != null, 60)
	await _test_bearers()
	await _test_no_army()
	await _test_verdict()
	await _test_mausoleum()
	await _test_sworn_knife()
	await _test_sarcophagus()
	await _test_oath()
	await _test_class_line()


func _ready_up() -> void:
	release_all()
	await clear_horde()
	await _mend()
	for summon in army.summons.duplicate():
		army.dismiss(summon)
	army.graves.clear()
	await place(OPEN_GROUND)


func _count_bearers() -> int:
	return rule.bearers.get_all().size()


func _last_landing() -> int:
	return _landed.back().landing


func _hit_player() -> int:
	_blow(-1, 2.0)
	await frames(3)
	return _last_landing()


func _test_bearers() -> void:
	section("Shield-bearers")
	await _begin_pair(&"tomb_templar")
	check("the rule runs", rule != null)
	for n in 3:
		await _ready_up()
		var near: Summon = _raise(player.global_position + Vector3(1.5, 0.0, 0.0))
		var far: Summon = _raise(player.global_position + Vector3(6.0, 0.0, 0.0))
		await frames(2)
		var post: Vector3 = near.position
		_break_by(-1)
		await frames(3)
		check("break %d: each summon takes a piece" % (n + 1), _count_bearers() == 2)
		await place(post + Vector3(-1.0, 0.0, 0.0))
		var before: float = health.get_current_health()
		check("the bearer takes the blow", await _hit_player() == AegisBlow.Landing.DIVERTED and is_equal_approx(health.get_current_health(), before))
		check("the next goes through", await _hit_player() == AegisBlow.Landing.HEALTH and health.get_current_health() < before)
		check("the one after is taken", await _hit_player() == AegisBlow.Landing.DIVERTED)
		await frames(3)
		check("two blows and it falls", not near.is_alive() and _count_bearers() == 1)
		check("and leaves a grave", army.graves.find_nearest(post, 1.5) != null)
		await _hit_player()
		check("far from the other nobody helps", await _hit_player() == AegisBlow.Landing.HEALTH)
		check("it stands where it stood", far.position.distance_to(player.global_position + Vector3(5.5, 0.0, 0.0)) < 1.5)
		check("the pieces go when the barrier returns", await _wait_for(func() -> bool: return barrier.is_up(), 400) and _count_bearers() == 0 and far.is_alive())
	await _ready_up()
	for n in 12:
		_raise(player.global_position + _around(n, 12, 3.0))
	barrier._current = barrier.get_full()
	_break_by(-1)
	await frames(3)
	var broken: BarrierBreak = _breaks.back()
	check("one for each piece, eight at most", _count_bearers() == mini(broken.pieces, 8), "%d of %d pieces" % [_count_bearers(), broken.pieces])


func _test_no_army() -> void:
	section("No army")
	for n in 3:
		await _ready_up()
		_break_by(-1)
		await frames(3)
		check("three of the dead rise", _count_bearers() == 3 and army.summons.all(func(summon: Summon) -> bool: return summon.is_passing()))
		await frames(30)
		var one: Summon = rule.bearers.get_all()[0].summon
		await place(one.position + Vector3(0.8, 0.0, 0.0))
		await _hit_player()
		await _hit_player()
		await _hit_player()
		await frames(3)
		check("they catch blows and leave graves", not one.is_alive() and army.graves.count() == 1)
	player.traits.remove(&"deathwatch")
	await frames(3)
	check("without the Fusion the rule is gone", rule == null and barrier.diverters.is_empty() and barrier.piece_takers.is_empty())
	player.traits.add(&"deathwatch")


func _test_verdict() -> void:
	section("Verdict of the Fallen")
	await _begin_pair(&"tomb_templar")
	var ability: Ability = _use_form(&"retribution")
	for n in 3:
		_stop(ability)
		await _ready_up()
		# Start with no blows owed.
		ability._seen = barrier.blow_count
		var graveside: Array[int] = []
		for m in 2:
			var at: Vector3 = player.global_position + Vector3(12.0 * (m * 2 - 1), 0.0, 0.0)
			graveside.append(_stand_at(at + Vector3(0.0, 0.0, 1.0)))
			_raise(at).health = 0.0
		var near: int = _stand_at(player.global_position + Vector3(0.0, 0.0, -3.0))
		await frames(3)
		ability._cooldown_left = 0.0
		await _wait_for(func() -> bool: return not AegisHammers.of(self).get_drops().is_empty(), 20)
		_stop(ability)
		check("fall %d: one hammer for each" % (n + 1), AegisHammers.of(self).get_drops().size() == 3, "%d" % AegisHammers.of(self).get_drops().size())
		await frames(50)
		check("beside the graves", graveside.all(func(index: int) -> bool: return _lost(index) > 0.0) and _lost(near) > 0.0)
	_stop(ability)
	await _ready_up()
	ability._seen = barrier.blow_count
	for m in 10:
		_raise(player.global_position + _around(m, 10, 4.0)).health = 0.0
	_stand_at(player.global_position + Vector3(0.0, 0.0, -3.0))
	await frames(3)
	ability._cooldown_left = 0.0
	await _wait_for(func() -> bool: return not AegisHammers.of(self).get_drops().is_empty(), 20)
	check("the usual limit holds", AegisHammers.of(self).get_drops().size() == 1 + int(ability.value("most")), "%d" % AegisHammers.of(self).get_drops().size())


func _test_mausoleum() -> void:
	section("Mausoleum")
	await _begin_pair(&"tomb_templar")
	var ability: Ability = _use_form(&"bastion")
	for n in 3:
		_stop(ability)
		await _ready_up()
		await _wait_for(func() -> bool: return _find_all("BastionRing").is_empty() and _find_all("Mausoleum").is_empty(), 500)
		_stand_at(player.global_position + Vector3(0.0, 0.0, 1.5))
		ability._cooldown_left = 0.0
		await frames(12)
		_stop(ability)
		var tombs: Array[Node] = _find_all("Mausoleum")
		check("ring %d has its tomb" % (n + 1), tombs.size() == 1)
		if tombs.is_empty():
			continue
		var center: Vector3 = tombs[0].ring.global_position
		var radius: float = tombs[0].ring.radius
		for m in 3:
			_raise(center + _around(m, 3, 2.0)).health = 0.0
		_raise(center + Vector3(radius + 3.0, 0.0, 0.0)).health = 0.0
		await frames(3)
		check("those who fall inside stand as stone", tombs[0].count_standing() == 3)
		check("their graves wait", army.graves.count() == 1)
		var outside: Array[int] = []
		for m in 8:
			outside.append(_stand_at(center + Vector3.FORWARD.rotated(Vector3.UP, TAU * (m + 0.5) / 8) * (radius + 1.6)))
		await _wait_for(func() -> bool: return _find_all("Mausoleum").is_empty(), 500)
		check("they topple outward", outside.filter(func(index: int) -> bool: return _lost(index) > 0.0).size() >= 3)
		check("each leaves its grave there", army.graves.find_near(center, radius + 4.5).filter(func(grave: Grave) -> bool: return RiftSpots.flat_distance(grave.position, center) > radius).size() >= 3)


func _test_sworn_knife() -> void:
	section("Sworn Knife")
	await _begin_pair(&"tomb_templar")
	for n in 3:
		await _ready_up()
		var ability: Ability = _use_form(&"shadow_assassin")
		if not await _wait_for(func() -> bool: return army.count_of(ArmySim.Unit.ASSASSIN) > 0, 300):
			_raise(player.global_position + Vector3(0.0, 0.0, 1.0), ArmySim.Unit.ASSASSIN)
		await frames(100)
		var tough: int = _spawn_brute(player.global_position + Vector3(0.0, 0.0, -6.0))
		horde.agents.speeds[tough] = 0.0
		var striker: int = _stand_at(player.global_position + Vector3(4.0, 0.0, 0.0))
		await frames(200)
		check("knife %d chooses nobody by itself" % (n + 1), _lost(tough) == 0.0 and _lost(striker) == 0.0)
		_blow(striker, 1.0)
		check("it stabs whoever strikes the barrier", await _wait_for(func() -> bool: return _lost(striker) > 20.0, 30) and _lost(tough) == 0.0, "%.0f" % _lost(striker))
		await frames(25)
		var first: float = _lost(striker)
		var strikes: int = ability._strikes
		_blow(striker, 1.0)
		await frames(40)
		check("not twice in two seconds", ability._strikes == strikes, "%.0f" % (_lost(striker) - first))
		await frames(80)
		_blow(striker, 1.0)
		check("then again", await _wait_for(func() -> bool: return ability._strikes == strikes + 1, 40))
		remove_abilities()
		_stop(_use(&"shield_throw", 0, 0, 1))


func _test_sarcophagus() -> void:
	section("Sarcophagus")
	await _begin_pair(&"tomb_templar")
	var ability: Ability = _use(&"sarcophagus", 0, 0, 1)
	for n in 3:
		_stop(ability)
		await _ready_up()
		var middle: Vector3 = player.global_position + Vector3(0.0, 0.0, -6.0)
		var group: Array[int] = []
		for m in 7:
			group.append(_stand_at(middle + _around(m, 7, 1.2)))
		var crowd: int = _stand_at(middle + Vector3(6.0, 0.0, 0.0))
		for m in 6:
			_stand_at(middle + Vector3(6.0, 0.0, 0.0) + _around(m, 6, 0.8))
		ability._cooldown_left = 0.0
		await _wait_for(func() -> bool: return not _find_all("StoneCoffin").is_empty(), 20)
		_stop(ability)
		var coffins: Array[Node] = _find_all("StoneCoffin")
		if coffins.is_empty():
			check("a coffin shuts", false)
			continue
		var coffin: StoneCoffin = coffins[0]
		check("coffin %d holds five" % (n + 1), coffin.inside.size() == 5)
		var inside: Array[Foe] = coffin.inside.duplicate()
		await frames(30)
		check("they are shut in", inside.all(func(foe: Foe) -> bool: return RiftSpots.flat_distance(foe.get_position(), coffin.global_position) < 0.9))
		for m in 7:
			_blow(crowd, 0.5)
			await frames(2)
		await frames(2)
		check("each blow is dealt inside, five at most", coffin.blow_count == 5 and inside.all(func(foe: Foe) -> bool: return absf(foe.get_health_share() * TOUGH - TOUGH) > 0.0))
		check("it opens after three seconds", await _wait_for(func() -> bool: return not is_instance_valid(coffin), 260))
		check("the lid flies into the crowd", _count_hurt() > 5, "%d hurt" % _count_hurt())
		check("nobody is lost", _is_everybody_safe())
	_stop(ability)
	await _ready_up()
	var brute: int = _spawn_brute(player.global_position + Vector3(0.0, 0.0, -5.0))
	ability._cooldown_left = 0.0
	await _wait_for(func() -> bool: return not _find_all("StoneCoffin").is_empty(), 20)
	_stop(ability)
	await frames(60)
	var place_of: Vector3 = horde.agents.positions[brute]
	var heavy: StoneCoffin = _find_all("StoneCoffin")[0]
	check("a heavy enemy is shut in alone", heavy.inside.size() == 1 and RiftSpots.flat_distance(place_of, heavy.global_position) < 0.6)
	await frames(45)
	check("it breaks out after a second and a half", not heavy.is_shut())
	await _ready_up()
	var boss: BigEnemy = _add_boss(player.global_position + Vector3(0.0, 0.0, -7.0))
	boss.get_node("AI").set_physics_process(false)
	await frames(3)
	var before: float = boss.health.get_ratio()
	ability._cooldown_left = 0.0
	check("a boss is struck by the lid", await _wait_for(func() -> bool: return boss.health.get_ratio() < before, 90))
	boss.free()


func _test_oath() -> void:
	section("Break the Oath")
	await _begin_pair(&"tomb_templar")
	for n in 3:
		await _ready_up()
		for m in 4:
			_raise(player.global_position - _ahead() * 5.0 + _around(m, 4, 1.0))
		var from: Vector3 = player.global_position
		var crowd: Array[int] = []
		for m in 40:
			@warning_ignore("integer_division")
			crowd.append(_stand_at(from + _ahead() * (4.0 + m / 8 * 0.7) + _ahead().cross(Vector3.UP) * (m % 8 - 3.5) * 0.45))
		await frames(2)
		_press()
		await frames(4)
		check("oath %d breaks the barrier" % (n + 1), barrier.is_broken())
		var marches: Array[Node] = _find_all("OathMarch")
		check("four stand in a row", marches.size() == 1 and marches[0].row.size() == 4 and marches[0].row.all(func(summon: Summon) -> bool: return (summon.position - from).dot(_ahead()) > 1.0))
		var most: Array[int] = [0]
		await _wait_for(func() -> bool:
			if is_instance_valid(marches[0]) and not marches[0].is_queued_for_deletion():
				most[0] = maxi(most[0], marches[0].pushed.size())
			return _find_all("OathMarch").is_empty(), 150)
		check("they push the crowd, thirty at most", most[0] > 15 and most[0] <= 30, "%d" % most[0])
		check("ten meters on they stand as bearers", _count_bearers() == 4 and rule.bearers.get_all().all(func(one: ShieldBearers.Bearer) -> bool: return absf((one.post - from).dot(_ahead()) - 11.5) < 1.5))
		check("the player is Broken the whole time", barrier.get_broken_left() > 2.0)
		_press()
		await frames(4)
		var second: Array[Node] = _find_all("OathMarch")
		check("while Broken three passing dead march", second.size() == 1 and second[0].row.size() == 3 and second[0].row.all(func(summon: Summon) -> bool: return summon.is_passing()))
		await _wait_for(func() -> bool: return _find_all("OathMarch").is_empty(), 150)
	await _ready_up()
	_press()
	await frames(4)
	var last: Array[Node] = _find_all("OathMarch")
	check("with no army the dead march", last.size() == 1 and last[0].row.size() == 3)
	await _wait_for(func() -> bool: return _find_all("OathMarch").is_empty(), 150)
	await frames(60)
	check("everybody is safe", _is_everybody_safe())


func _test_class_line() -> void:
	section("The Tomb Templar line")
	await _begin_pair(&"tomb_templar", 3)
	for n in 3:
		await _ready_up()
		var bearer: Summon = _raise(player.global_position + Vector3(1.2, 0.0, 0.0))
		var foes: Array[int] = []
		for m in 4:
			foes.append(_stand_at(bearer.position + Vector3(1.6 + 0.4 * m, 0.0, 0.4 * m)))
		_break_by(-1)
		await frames(3)
		await place(bearer.position + Vector3(-1.0, 0.0, 0.0))
		_blow(foes[0], 1.0)
		check("Shield Bash %d throws them back" % (n + 1), await _wait_for(func() -> bool: return foes.all(func(index: int) -> bool: return _lost(index) > 0.0), 10))
	await _begin_pair(&"tomb_templar", 5)
	for n in 3:
		await _ready_up()
		var one: Summon = _raise(player.global_position + Vector3(3.0, 0.0, 0.0))
		_break_by(-1)
		await frames(280)
		var target: int = _stand_at(player.global_position + Vector3(8.0, 0.0, 0.0))
		check("Last Relief %d waits for the barrier" % (n + 1), _lost(target) == 0.0 and _count_bearers() == 1)
		check("then they charge outward", await _wait_for(func() -> bool: return _lost(target) > 0.0, 120) and barrier.is_up())
		await frames(40)
		check("and are free again", not one.is_led)
	check("the skill recovers sooner", player.traits.has(&"fusion_skill_haste"))
