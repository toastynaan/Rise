extends "res://tests/aegis_guard_harness.gd"
## Tests the Recoil Fusion (Force + Aegis): dents and the launch, the crater,
## what stops a flight, Wingspan, Long Drop, Back Blast, Springboard, Human
## Cannon and the Recoil Knight line.
## Run with: tests/run_all.sh recoil

var rule: RecoilRule:
	get:
		return RecoilRule.of(player)


func _run_tests() -> void:
	_listen()
	await _test_dents()
	await _test_launch()
	await _test_crowd()
	await _test_wingspan()
	await _test_long_drop()
	await _test_back_blast()
	await _test_springboard()
	await _test_cannon()
	await _test_class_line()


## Back to the start, with a full barrier, no dents and a launch ready.
func _ready_up() -> void:
	release_all()
	await clear_horde()
	await _mend()
	if rule.flight.is_flying():
		await _wait_for(func() -> bool: return not rule.flight.is_flying(), 200)
	rule.use_dents()
	rule._wait = 0.0
	await place(OPEN_GROUND)


func _dent(count: int) -> void:
	for n in count:
		_blow(-1, 0.1)
		await frames(2)
	barrier._current = barrier.get_full()


func _jump() -> void:
	player.get_node("Jump").request()


func _land() -> bool:
	return await _wait_for(func() -> bool: return not rule.flight.is_flying(), 150)


func _test_dents() -> void:
	section("Dents")
	await _begin_pair(&"recoil_knight")
	check("the rule runs", rule != null)
	await _ready_up()
	_dent(3)
	await frames(10)
	check("each blow leaves one", rule.get_dents() == 3)
	await _dent(5)
	check("five at most", rule.get_dents() == 5)
	_break_by(-1)
	await frames(3)
	check("a broken barrier loses them", rule.get_dents() == 0)
	_blow(-1, 1.0)
	await frames(3)
	check("none form while Broken", rule.get_dents() == 0)
	await _ready_up()
	await _dent(1)
	var shots: int = rule.flight.shots
	_jump()
	await frames(5)
	check("one is not enough", rule.flight.shots == shots and rule.get_dents() == 1)


func _test_launch() -> void:
	section("The launch")
	await _begin_pair(&"recoil_knight")
	for dents: int in [2, 3, 5]:
		await _ready_up()
		await _dent(dents)
		Input.action_press("move_forward")
		await frames(2)
		var from: Vector3 = player.global_position
		var full: float = barrier.get_current()
		_jump()
		await _wait_for(func() -> bool: return rule.flight.is_flying(), 10)
		check("%d dents are used up" % dents, rule.get_dents() == 0)
		check("it lands", await _land())
		var flown: float = RiftSpots.flat_distance(from, rule.flight.last_place)
		check("three meters for each", absf(flown - dents * 3.0) < 1.6, "%.1f m" % flown)
		check("it restores nothing", barrier.get_current() <= full)
	await _dent(3)
	var shots: int = rule.flight.shots
	_jump()
	await frames(10)
	check("not twice within three seconds", rule.flight.shots == shots and rule.get_dents() >= 2)
	await _ready_up()
	await _dent(4)
	var start: Vector3 = player.global_position
	_jump()
	await frames(14)
	var height: float = player.global_position.y - start.y
	check("standing still goes straight up", height > 1.8 and RiftSpots.flat_distance(start, player.global_position) < 0.4, "%.1f m" % height)
	check("and comes down", await _land())
	var up_radius: float = rule.flight.last_radius
	rule.flight.fire(_ahead(), 6.0, 4)
	await _land()
	check("harder", up_radius > rule.flight.last_radius, "%.1f and %.1f m" % [up_radius, rule.flight.last_radius])
	await _ready_up()
	rule.flight.fire(_ahead(), 15.0, 5)
	await frames(8)
	check("a blow still lands in the air", _blow(-1, 2.0) or barrier.get_share() < 1.0)
	await _land()


func _test_crowd() -> void:
	section("What is in the way")
	await _begin_pair(&"recoil_knight")
	for n in 3:
		await _ready_up()
		var row: Array[int] = []
		for m in 5:
			row.append(_stand_at(player.global_position + _ahead() * (3.0 + m * 1.5)))
		rule.flight.fire(_ahead(), 15.0, 5)
		var has_flown: Array[bool] = [false]
		await _wait_for(func() -> bool:
			has_flown[0] = has_flown[0] or row.any(func(index: int) -> bool: return horde.bodies.has(index, HordeBodies.Flag.FLYING))
			return not rule.flight.is_flying(), 150)
		check("flight %d throws the light ones" % (n + 1), has_flown[0] and row.all(func(index: int) -> bool: return _lost(index) > 0.0))
		await _ready_up()
		var brute: int = _spawn_brute(player.global_position + _ahead() * 5.0)
		horde.agents.speeds[brute] = 0.0
		var from: Vector3 = player.global_position
		rule.flight.fire(_ahead(), 15.0, 5)
		await _land()
		check("a heavy one stops it", RiftSpots.flat_distance(from, player.global_position) < 6.5, "%.1f m" % RiftSpots.flat_distance(from, player.global_position))
		check("and takes the crater", _lost(brute) > aegis.get_answer_damage())
	await _ready_up()
	var boss: BigEnemy = _add_boss(player.global_position + _ahead() * 6.0)
	boss.get_node("AI").set_physics_process(false)
	await frames(3)
	var before: float = boss.health.get_ratio()
	var start: Vector3 = player.global_position
	rule.flight.fire(_ahead(), 15.0, 5)
	await _land()
	check("so does a boss", RiftSpots.flat_distance(start, player.global_position) < 7.0 and boss.health.get_ratio() < before)
	boss.free()
	await _ready_up()
	for m in 30:
		horde.spawn(0, player.global_position + _around(m, 30, 1.2))
	await frames(3)
	check("the crowd does not hold it", await _fly_out(12.0) > 9.0)
	await _ready_up()
	await place(Vector3(0.0, 0.0, 12.0))
	rule.flight.fire(Vector3.BACK, 60.0, 5)
	check("a wall ends it", await _land() and horde.nav.is_walkable_at(player.global_position))


func _fly_out(reach: float) -> float:
	var from: Vector3 = player.global_position
	rule.flight.fire(_ahead(), reach, 4)
	await _land()
	return RiftSpots.flat_distance(from, player.global_position)


func _test_wingspan() -> void:
	section("Wingspan")
	await _begin_pair(&"recoil_knight")
	var ability: Ability = _use_form(&"guardian_shields")
	_stop(ability)
	for n in 3:
		await _ready_up()
		var side: Vector3 = _ahead().cross(Vector3.UP)
		var left: int = _stand_at(player.global_position + _ahead() * 5.0 + side * 2.7)
		var right: int = _stand_at(player.global_position + _ahead() * 7.0 - side * 2.7)
		var outside: int = _stand_at(player.global_position + _ahead() * 6.0 + side * 5.2)
		rule.flight.fire(_ahead(), 15.0, 5)
		await frames(8)
		var widest: float = 0.0
		for shield: OrbitShield in ability._shields:
			widest = maxf(widest, absf(RiftSpots.flat(shield.global_position - player.global_position).dot(side)))
		check("flight %d spreads the wings" % (n + 1), widest > 1.4, "%.1f m" % widest)
		await _land()
		check("they mow three meters out", _lost(left) > 0.0 and _lost(right) > 0.0 and _lost(outside) == 0.0, "%.0f %.0f" % [_lost(left), _lost(right)])
	await frames(20)
	check("then they circle again", ability._shields.all(func(shield: OrbitShield) -> bool: return RiftSpots.flat_distance(shield.global_position, player.global_position) < 2.5))


func _test_long_drop() -> void:
	section("Long Drop")
	await _begin_pair(&"recoil_knight")
	var ability: Ability = _use_form(&"retribution")
	for n in 3:
		_stop(ability)
		await _ready_up()
		_blow(-1, 0.1)
		_blow(-1, 0.1)
		await frames(2)
		var brute: int = _spawn_brute(player.global_position + _ahead() * 14.0)
		horde.agents.speeds[brute] = 0.0
		var near: int = _stand_at(player.global_position + Vector3(4.0, 0.0, 0.0))
		ability._cooldown_left = 0.0
		await frames(60)
		check("wait %d: the hammers hang" % (n + 1), AegisHammers.of(self).get_drops().is_empty() and _lost(near) == 0.0 and _count_hanging(ability) >= 1, "%d" % _count_hanging(ability))
		rule.flight.fire(_ahead(), 9.0, 3)
		await _land()
		var fell: bool = await _wait_for(func() -> bool: return not AegisHammers.of(self).get_drops().is_empty(), 20)
		_stop(ability)
		check("a landing lets them fall", fell)
		var drops: Array[AegisHammers.Drop] = AegisHammers.of(self).get_drops()
		check("the toughest by the crater first", fell and drops[0].foe != null and drops[0].foe.get_key() == horde.agents.serials[brute])
		await frames(80)
	await _ready_up()
	var foe: int = _stand_at(player.global_position + Vector3(4.0, 0.0, 0.0))
	ability._cooldown_left = 0.0
	await frames(150)
	check("with no launch they wait", _lost(foe) == 0.0)
	check("three seconds, no longer", await _wait_for(func() -> bool: return _lost(foe) > 0.0, 80))


func _count_hanging(ability: Ability) -> int:
	return ability._long_drop._shown.filter(func(hammer: MeshInstance3D) -> bool: return hammer.visible).size()


func _test_back_blast() -> void:
	section("Back Blast")
	await _begin_pair(&"recoil_knight")
	var ability: Ability = _use_form(&"kinetic_explosion")
	for n in 3:
		await _ready_up()
		_stop(ability)
		var way: Vector3 = _ahead()
		var behind: Array[int] = []
		for m in 4:
			behind.append(_stand_at(player.global_position - way * 2.0 + way.cross(Vector3.UP) * (m - 1.5)))
		var ahead: int = _stand_at(player.global_position + way * 2.0 + way.cross(Vector3.UP) * 3.0)
		var from: Vector3 = player.global_position
		rule.flight.fire(way, 12.0, 4)
		await frames(3)
		check("launch %d throws those behind" % (n + 1), behind.all(func(index: int) -> bool: return horde.bodies.has(index, HordeBodies.Flag.FLYING)) and _lost(ahead) == 0.0)
		await _land()
		await frames(40)
		check("the other way", behind.all(func(index: int) -> bool: return (horde.agents.positions[index] - from).dot(way) < -3.5))
	await _ready_up()
	var near: int = _stand_at(player.global_position + Vector3(2.0, 0.0, 0.0))
	rule.flight.fire(Vector3.ZERO, 6.0, 3)
	await frames(4)
	check("straight up presses them flat", horde.bodies.has(near, HordeBodies.Flag.DOWN))
	await _land()


func _test_springboard() -> void:
	section("Springboard")
	await _begin_pair(&"recoil_knight")
	var ability: Ability = _use(&"springboard", 0, 0, 1)
	for n in 3:
		_stop(ability)
		await _ready_up()
		for disc in _find_all("ForceDisc"):
			disc.free()
		var middle: Vector3 = player.global_position + _ahead() * 7.0
		var group: Array[int] = []
		for m in 6:
			group.append(_stand_at(middle + _around(m, 6, 0.9)))
		ability._cooldown_left = 0.0
		await frames(20)
		_stop(ability)
		var discs: Array[Node] = _find_all("ForceDisc")
		check("disc %d opens over the group" % (n + 1), discs.size() == 1 and discs[0].global_position.distance_to(middle) < 1.6)
		var shots: int = rule.flight.shots
		var from: Vector3 = player.global_position
		rule.flight.fire(_ahead(), 9.0, 3)
		check("flying into it fires the player on", await _wait_for(func() -> bool: return rule.flight.shots == shots + 2, 60))
		await _land()
		var flown: float = RiftSpots.flat_distance(from, player.global_position)
		check("as far as the last time", flown > 12.0, "%.1f m" % flown)
		check("the disc strikes the group", group.all(func(index: int) -> bool: return _lost(index) > 0.0))
		await frames(20)
		check("each works once", _find_all("ForceDisc").is_empty())


func _test_cannon() -> void:
	section("Human Cannon")
	await _begin_pair(&"recoil_knight")
	for n in 3:
		await _ready_up()
		var from: Vector3 = player.global_position
		_press()
		await _land()
		var plain: float = rule.flight.last_radius
		check("shot %d goes 15 m" % (n + 1), absf(RiftSpots.flat_distance(from, player.global_position) - 15.0) < 2.0, "%.1f m" % RiftSpots.flat_distance(from, player.global_position))
		await _ready_up()
		await _dent(4)
		_press()
		await _land()
		check("dents widen the crater", rule.get_dents() == 0 and rule.flight.last_radius > plain + 1.0, "%.1f and %.1f m" % [plain, rule.flight.last_radius])
		await _ready_up()
		_break_by(-1)
		await frames(3)
		from = player.global_position
		_press()
		await _land()
		check("half as far while Broken", absf(RiftSpots.flat_distance(from, player.global_position) - 7.5) < 1.6, "%.1f m" % RiftSpots.flat_distance(from, player.global_position))


func _test_class_line() -> void:
	section("The Recoil Knight line")
	await _begin_pair(&"recoil_knight", 3)
	for n in 3:
		await _ready_up()
		var row: Array[int] = []
		for m in 12:
			row.append(_stand_at(player.global_position + _ahead() * (2.5 + 0.6 * m)))
		var from: Vector3 = player.global_position
		rule.flight.fire(_ahead(), 15.0, 5)
		await _wait_for(func() -> bool: return rule.flight._carried.size() >= 8, 60)
		check("Battering Body %d takes eight along" % (n + 1), rule.flight._carried.size() == 8)
		await _land()
		var near: int = row.filter(func(index: int) -> bool: return (horde.agents.positions[index] - from).dot(_ahead()) > 11.0).size()
		check("they land with the player", near >= 6, "%d" % near)
		check("nobody is still held", rule.flight._carried.is_empty())
	await frames(60)
	check("all are safe", _is_everybody_safe())
	await _begin_pair(&"recoil_knight", 5)
	await _ready_up()
	await _dent(5)
	await frames(3)
	var push: PlayerCrowdPush = player.get_node("CrowdPush")
	check("Immovable: the crowd cannot push", push.ignored_by.has(&"immovable_object"))
	for n in 3:
		await clear_horde()
		var front: Array[int] = []
		for m in 4:
			front.append(_stand_at(player.global_position + Vector3(2.0 + m * 0.7, 0.0, 0.0)))
		var back: int = _stand_at(player.global_position + Vector3(-3.0, 0.0, 0.0))
		_blow(front[0], 0.1)
		await frames(4)
		check("blow %d throws that side back" % (n + 1), front.all(func(index: int) -> bool: return horde.bodies.has(index, HordeBodies.Flag.FLYING)) and _lost(back) == 0.0)
	rule.use_dents()
	await frames(3)
	check("only with five dents", not push.ignored_by.has(&"immovable_object"))
	check("the skill recovers sooner", player.traits.has(&"fusion_skill_haste"))
	player.traits.remove(&"recoil")
	await frames(3)
	check("without the Fusion nothing moves the player", rule == null and player.skills.movers.is_empty())
