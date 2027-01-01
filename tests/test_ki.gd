extends "res://tests/void_harness.gd"
## Tests the Ki school: Ruptured bodies, heavy blows, safe moments, blows of
## the swarm that can miss, and the five abilities at every tier.
## The classes are in test_ki_classes.gd.
## Run with: tests/run_all.sh ki

const KI_LEFTOVERS: Array[String] = ["SpiritFist", "HeavensPalm", "KiWaveFront", "KiBeam", "KiImages"]
const KI_PASSIVES: Array[StringName] = [&"pressure_points", &"follow_through", &"open_ground"]

var ki: KiRules
var ruptures: RuptureRules
var _blows: Array[HeavyBlow] = []


func _run_tests() -> void:
	ki = KiRules.find(self)
	ruptures = RuptureRules.find(self)
	ki.heavy_landed.connect(func(blow: HeavyBlow) -> void: _blows.append(blow))
	await _test_ruptured()
	await _test_passives()
	await _test_heavy_blows()
	await _test_misses()
	await _test_flurry()
	await _test_palm()
	await _test_fists()
	await _test_wave()
	await _test_afterimage()
	await _test_never_there()


func _start() -> void:
	await _reset()
	for kind in KI_LEFTOVERS:
		for node in _find_all(kind):
			node.free()
	for passive in KI_PASSIVES:
		player.traits.remove(passive)
	health.invulnerable = true
	health.set("_safe_until_tick", 0)
	health.set("_blocked_until_tick", 0)
	ki.set("_safe_again", 0)
	_blows.clear()
	await frames(2)


func _kill(index: int, way: Vector3 = Vector3.ZERO) -> void:
	var hit: HitInfo = _make_hit(TOUGH * 2.0)
	hit.force = 5.0
	horde.damage_agent(index, hit, way)


func _lost(index: int) -> float:
	return horde.agents.max_healths[index] - horde.agents.healths[index]


func _count_with(kind: int) -> int:
	var count: int = 0
	for index in horde.get_count():
		if horde.agents.healths[index] > 0.0 and horde.status.has(index, kind):
			count += 1
	return count


func _count_hurt() -> int:
	var count: int = 0
	for index in horde.get_count():
		if _lost(index) > 0.0:
			count += 1
	return count


func _count_down() -> int:
	var count: int = 0
	for index in horde.get_count():
		if KiFloor.is_down(horde, index):
			count += 1
	return count


func _test_ruptured() -> void:
	section("Ruptured")
	await _start()
	horde.spawn(0, FAR_AWAY)
	horde.bodies.hold(0, 9.0)
	await _hold_crowd(FAR_AWAY, 3, 1.3)
	horde.status.apply(0, Status.Kind.RUPTURED, 5.0, 30.0)
	await frames(20)
	check("nothing bursts while it lives", _count_hurt() == 0)
	_kill(0)
	await frames(4)
	check("its body bursts and hurts all beside it", _count_hurt() == 3, "%d of 3" % _count_hurt())
	check("the burst Ruptures one enemy more", _count_with(Status.Kind.RUPTURED) == 1)

	await _start()
	for n in 10:
		horde.spawn(0, FAR_AWAY + Vector3(2.0 * n, 0.0, 0.0))
		horde.agents.healths[n] = 1.0
		horde.bodies.hold(n, 9.0)
	await frames(2)
	horde.status.apply(0, Status.Kind.RUPTURED, 5.0, 100.0)
	_kill(0)
	await frames(60)
	check("a chain ends after six jumps", horde.get_count() <= 3 and horde.get_count() >= 2, "%d of 10 are left" % horde.get_count())

	await _start()
	horde.spawn(1, FAR_AWAY)
	horde.agents.healths[0] = 10.0
	await _hold_crowd(FAR_AWAY, 2, 1.5)
	horde.status.apply(0, Status.Kind.RUPTURED, 5.0, 30.0)
	_kill(0)
	await frames(4)
	check("a heavy enemy bursts too", _count_hurt() == 2)

	await _start()
	var boss: BigEnemy = _add_boss(OPEN_GROUND + Vector3(0.0, 0.0, -14.0))
	await frames(2)
	await _hold_crowd(boss.global_position, 6, 3.0)
	ruptures.rupture_foe(Foe.from_boss(boss), 5.0, 30.0)
	check("a boss can be Ruptured", boss.status.has(Status.Kind.RUPTURED))
	for n in 3:
		var hit: HitInfo = _make_hit(1.0, Schools.School.KI)
		ki.open_blow(hit, player.global_position, Vector3.FORWARD)
		boss.take_hit(hit, Vector3.FORWARD)
		await frames(3)
	check("a heavy blow on it hurts the crowd around, once a second", is_equal_approx(_lost(0), 30.0), "lost %.0f" % _lost(0))
	boss.free()


func _test_passives() -> void:
	section("Ki passives")
	await _start()
	give(&"pressure_points")
	await frames(3)
	horde.spawn(0, FAR_AWAY)
	horde.bodies.hold(0, 9.0)
	await _hold_crowd(FAR_AWAY, 4, 1.3)
	horde.status.apply(0, Status.Kind.RUPTURED, 5.0, 30.0)
	_kill(0)
	await frames(4)
	check("Pressure Points: two are Ruptured", _count_with(Status.Kind.RUPTURED) == 2)

	await _start()
	give(&"follow_through")
	await frames(3)
	horde.spawn(0, FAR_AWAY)
	spawn_tough(FAR_AWAY + Vector3(4.2, 0.0, 0.0))
	spawn_tough(FAR_AWAY + Vector3(-1.6, 0.0, 0.0))
	for n in 3:
		horde.bodies.hold(n, 9.0)
	await frames(2)
	horde.status.apply(0, Status.Kind.RUPTURED, 5.0, 30.0)
	var ahead: int = horde.agents.serials[1]
	var behind: int = horde.agents.serials[2]
	_kill(0, Vector3.RIGHT)
	await frames(4)
	check("Follow Through: the burst reaches 4 m along the blow, and not behind", _lost(horde.agents.find(ahead)) > 0.0 and _lost(horde.agents.find(behind)) == 0.0)

	await _start()
	give(&"open_ground")
	await frames(3)
	horde.spawn(0, FAR_AWAY)
	horde.bodies.hold(0, 9.0)
	await _hold_crowd(FAR_AWAY, 3, 1.3)
	horde.status.apply(0, Status.Kind.RUPTURED, 5.0, 30.0)
	_kill(0)
	await frames(6)
	check("Open Ground: survivors are knocked down", _count_down() == 3, "%d of 3" % _count_down())
	await frames(70)
	check("they stand up after a second", _count_down() == 0)


func _test_heavy_blows() -> void:
	section("Heavy blows and safe moments")
	await _start()
	await _hold_crowd(OPEN_GROUND + Vector3(0.0, 0.0, -2.0), 4, 0.8)
	var hit: HitInfo = _make_hit(5.0, Schools.School.KI)
	ki.open_blow(hit, player.global_position, Vector3.FORWARD)
	Hits.circle(self, OPEN_GROUND + Vector3(0.0, 0.0, -2.0), 2.0, hit)
	await frames(3)
	check("one blow is told once, with all it struck", _blows.size() == 1 and _blows[0].foes.size() == 4, "%d blows" % _blows.size())
	var side: HitInfo = _make_hit(5.0, Schools.School.KI)
	side.is_secondary = true
	ki.open_blow(side, player.global_position, Vector3.FORWARD)
	Hits.circle(self, OPEN_GROUND, 4.0, side)
	await frames(3)
	check("a side effect is no heavy blow", _blows.size() == 1)
	await frames(30)
	var safe: int = 0
	for n in 240:
		ki.try_safe(0.2)
		await physics_frame
		if health.is_safe():
			safe += 1
	check("safe moments fill at most half the time", safe > 90 and safe <= 125, "%d of 240 ticks" % safe)


func _test_misses() -> void:
	section("Blows of the swarm")
	await _start()
	var missed: Array[Foe] = []
	var note: Callable = func(foe: Foe) -> void: missed.append(foe)
	horde.strikes.missed.connect(note)
	health.invulnerable = false
	health.max_health = 100000.0
	health.heal(100000.0)
	var before: float = health.get_current_health()
	spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -1.0))
	await _wait_for(func() -> bool: return health.get_current_health() < before, 90)
	check("without a rule the swarm still hurts by touch", health.get_current_health() < before)
	horde.strikes.ask(&"test", true)
	await frames(60)
	before = health.get_current_health()
	check("an enemy winds up", await _wait_for(func() -> bool: return not horde.strikes.get_winding().is_empty(), 120))
	check("and its blow lands", await _wait_for(func() -> bool: return health.get_current_health() < before, 60))
	await _wait_for(func() -> bool: return not horde.strikes.get_winding().is_empty(), 120)
	missed.clear()
	before = health.get_current_health()
	player.global_position += Vector3(0.0, 0.0, 6.0)
	await frames(25)
	check("who steps away is missed", missed.size() == 1 and health.get_current_health() >= before, "%d misses" % missed.size())
	missed.clear()
	for n in 200:
		health.block_damage_for(0.2)
		await physics_frame
	check("a blow in a safe moment is a miss", missed.size() > 0)
	horde.strikes.ask(&"test", false)
	horde.strikes.missed.disconnect(note)


func _test_flurry() -> void:
	section("Flurry")
	await _start()
	await _hold_crowd(OPEN_GROUND, 6, 1.8)
	_use(&"flurry", 0, 0, 1)
	await frames(200)
	check("Common: every third punch is a heavy blow", _blows.size() >= 2 and _blows.size() <= 3, "%d in 200 ticks" % _blows.size())

	await _start()
	for n in 5:
		horde.spawn(0, OPEN_GROUND + _around(n, 5, 1.7))
		horde.bodies.hold(n, 9.0)
		horde.agents.healths[n] = 1.0
	await frames(2)
	_use(&"flurry", 1, 0, 1)
	await frames(18)
	check("Uncommon: a kill is followed by three more punches at once", horde.get_count() == 1, "%d of 5 left" % horde.get_count())

	await _start()
	await _hold_crowd(OPEN_GROUND, 6, 1.8)
	_use(&"flurry", 2, 1, 1)
	await frames(200)
	check("Iron Fist: every second punch is heavy", _blows.size() >= 3, "%d" % _blows.size())

	await _start()
	horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -1.5)), 9.0)
	horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, 2.5)), 9.0)
	await frames(2)
	_use(&"flurry", 3, 1, 1)
	check("Epic: the back kick clears the space behind", await _wait_for(func() -> bool: return _lost(1) > 0.0, 120))

	await _start()
	await _hold_crowd(OPEN_GROUND, 8, 1.9)
	_use(&"flurry", 4, 0, 1)
	await frames(6)
	check("Six Arms: one round of punches reaches five enemies", _count_hurt() == 5, "%d" % _count_hurt())

	await _start()
	var way: Vector3 = SkillAim.get_flat_direction(player)
	for n in 9:
		horde.spawn(0, OPEN_GROUND + way * (1.6 + n))
		horde.agents.max_healths[n] = 5000.0
		horde.agents.healths[n] = 5000.0
		horde.bodies.hold(n, 9.0)
	await frames(2)
	_use(&"flurry", 5, 1, 1)
	await frames(80)
	check("The Last Punch: everybody in the lane dies", horde.get_count() == 0, "%d of 9 left" % horde.get_count())


func _test_palm() -> void:
	section("Palm Strike")
	await _start()
	horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -2.0)), 9.0)
	horde.spawn(0, OPEN_GROUND + Vector3(1.5, 0.0, 0.0))
	await frames(2)
	_use(&"palm_strike", 0, 0, 1)
	await frames(5)
	check("Common: the toughest is struck and Ruptured", _lost(0) > 0.0 and horde.status.has(0, Status.Kind.RUPTURED))
	check("it is a heavy blow", _blows.size() == 1)

	await _start()
	spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -1.5))
	for n in 6:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3((n % 3 - 1) * 0.8, 0.0, -3.0 - float(n / 3))), 9.0)
		horde.agents.healths[n + 1] *= 0.5
	await frames(2)
	_use(&"palm_strike", 1, 0, 1)
	check("Uncommon: the target Ruptures two it bumps into", await _wait_for(func() -> bool: return _count_with(Status.Kind.RUPTURED) >= 3, 50), "%d" % _count_with(Status.Kind.RUPTURED))

	await _start()
	await _hold_crowd(OPEN_GROUND, 6, 2.0)
	_use(&"palm_strike", 2, 0, 1)
	await frames(5)
	check("Open Palm: three are struck", _count_hurt() == 3, "%d" % _count_hurt())

	await _start()
	horde.spawn(0, OPEN_GROUND + Vector3(0.0, 0.0, -2.0))
	horde.agents.max_healths[0] = 200.0
	horde.agents.healths[0] = 55.0
	await frames(2)
	_use(&"palm_strike", 2, 1, 1)
	await frames(8)
	check("Death Touch: one left under a quarter dies", horde.get_count() == 0)

	await _start()
	horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -2.0)), 9.0)
	await frames(2)
	_use(&"palm_strike", 3, 0, 1)
	await frames(10)
	var first: float = _lost(0)
	await frames(70)
	check("Epic: it lands again from inside a second later", first > 0.0 and _lost(0) > first, "%.0f, then %.0f" % [first, _lost(0)])

	await _start()
	spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -2.0))
	await frames(2)
	_use(&"palm_strike", 4, 0, 1)
	await frames(100)
	check("Five Steps: it still walks after three steps", horde.get_count() == 1)
	check("and drops dead after the fifth", await _wait_for(func() -> bool: return horde.get_count() == 0, 90))


func _test_fists() -> void:
	section("Spirit Fists")
	await _start()
	for n in 6:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -5.0 - n)), 9.0)
	await frames(2)
	_use(&"spirit_fists", 0, 0, 1)
	await frames(50)
	check("Common: fists reach enemies far away, two each", _count_hurt() >= 2 and _count_hurt() <= 4, "%d" % _count_hurt())

	await _start()
	await _hold_crowd(OPEN_GROUND, 8, 5.0)
	var archer: BigEnemy = (load("res://scenes/enemies/archer.tscn") as PackedScene).instantiate()
	arena.add_child(archer)
	archer.global_position = OPEN_GROUND + Vector3(0.0, 0.0, -9.0)
	await frames(30)
	var ability: Ability = _use(&"spirit_fists", 1, 0, 1)
	await _wait_for(func() -> bool: return archer.health.get_ratio() < 1.0, 90)
	check("Uncommon: an archer is hit first", archer.health.get_ratio() < 1.0)
	ability.set("_cooldown_left", 100.0)
	archer.set("_stop_guard", 0)
	await _wait_for(func() -> bool: return int(archer.get_node("AI").get("_state")) == 1, 400)
	check("and what it prepares is stopped", archer.interrupt() and int(archer.get_node("AI").get("_state")) != 1)
	archer.free()

	await _start()
	await _hold_crowd(OPEN_GROUND, 14, 6.0)
	_use(&"spirit_fists", 2, 0, 1)
	await frames(3)
	check("Barrage: four fists", _find_all("SpiritFist").size() == 4, "%d" % _find_all("SpiritFist").size())
	await _start()
	await _hold_crowd(OPEN_GROUND, 14, 6.0)
	_use(&"spirit_fists", 2, 1, 1)
	check("Comet Fist: it lands heavy blows", await _wait_for(func() -> bool: return not _blows.is_empty(), 90))

	await _start()
	await _hold_crowd(OPEN_GROUND, 8, 6.0)
	_use(&"spirit_fists", 3, 0, 1).set("_cooldown_left", 100.0)
	await frames(3)
	for n in 4:
		var hit: HitInfo = _make_hit(1.0, Schools.School.KI)
		ki.open_blow(hit, player.global_position, Vector3.RIGHT)
		horde.damage_agent(0, hit, Vector3.RIGHT)
		await frames(3)
	check("Epic: heavy blows send one more fist, once a second", _find_all("SpiritFist").size() == 1, "%d" % _find_all("SpiritFist").size())

	await _start()
	await _hold_crowd(OPEN_GROUND + Vector3(0.0, 0.0, -8.0), 9, 1.5)
	ability = _use(&"spirit_fists", 4, 0, 1)
	ability.set("_volleys", 4)
	await _wait_for(func() -> bool: return _count_down() > 0, 60)
	check("Heaven's Palm: the group lies flat", _count_down() == 9, "%d of 9" % _count_down())


func _test_wave() -> void:
	section("Ki Wave")
	await _start()
	await _hold_crowd(OPEN_GROUND + Vector3(0.0, 0.0, -4.0), 6, 1.5)
	var brute: int = _spawn_brute(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
	await frames(2)
	_use(&"ki_wave", 0, 0, 1)
	await _wait_for(func() -> bool: return _count_down() == 6, 60)
	check("Common: normal enemies are knocked down", _count_down() == 6, "%d of 6" % _count_down())
	check("a heavy one is hit but stays up", _lost(brute) > 0.0 and not KiFloor.is_down(horde, brute))

	await _start()
	for n in 6:
		horde.bodies.hold(spawn_tough(OPEN_GROUND + Vector3(-1.5 + n * 0.6, 0.0, -4.0)), 9.0)
	await frames(2)
	_use(&"ki_wave", 1, 0, 1)
	await _wait_for(func() -> bool: return _count_down() == 6, 60)
	for n in 6:
		spawn_tough(OPEN_GROUND + Vector3(-1.5 + n * 0.6, 0.0, -4.7))
	check("Uncommon: the fallen trip those who come after", await _wait_for(func() -> bool: return _count_down() > 6, 50), "%d down" % _count_down())

	for form in 2:
		await _start()
		await _hold_crowd(OPEN_GROUND, 12, 5.0)
		_use(&"ki_wave", 2, form, 1)
		await frames(4)
		var waves: Array[Node] = _find_all("KiWaveFront")
		if form == 0:
			check("Long River: narrow and long", waves.size() == 1 and (waves[0] as KiWaveFront).width < 3.0 and (waves[0] as KiWaveFront).distance > 18.0)
		else:
			check("Two Shores: a wave on both sides", waves.size() == 2, "%d" % waves.size())

	await _start()
	var wave: KiWaveFront = KiWaveFront.new()
	wave.hit = _make_hit(1.0, Schools.School.KI)
	wave.rolls_back = true
	wave.distance = 60.0
	arena.add_child(wave)
	wave.launch(player.global_position, Vector3.LEFT)
	check("Epic: a wave that meets a wall rolls back", await _wait_for(func() -> bool: return is_instance_valid(wave) and bool(wave.get("_is_back")), 400))

	await _start()
	await _hold_crowd(OPEN_GROUND + SkillAim.get_flat_direction(player) * 5.0, 6, 1.0)
	_use(&"ki_wave", 4, 0, 1).set("_waves", 3)
	await frames(60)
	check("Unbroken Breath: the beam holds and hits again and again", _find_all("KiBeam").size() == 1 and _count_hurt() >= 3, "%d hurt" % _count_hurt())
	await frames(90)
	check("it ends after two seconds", _find_all("KiBeam").is_empty())


## Runs one way and then to the side, `turns` times.
func _weave(turns: int, ticks: int) -> void:
	for n in turns:
		release_all()
		Input.action_press("move_left" if n % 2 == 0 else "move_right")
		await frames(ticks)
	release_all()


func _test_afterimage() -> void:
	section("Afterimage")
	await _start()
	_use(&"afterimage", 0, 0, 1)
	var images: KiImages = KiImages.of(self)
	Input.action_press("move_left")
	await frames(120)
	check("a straight run leaves nothing", images.get_images().is_empty())
	release_all()
	Input.action_press("move_forward")
	await frames(14)
	check("a sharp turn leaves an image", images.get_images().size() == 1)
	release_all()
	var index: int = spawn_tough(images.get_images()[0].place + Vector3(1.0, 0.0, 0.0)) if not images.get_images().is_empty() else -1
	check("it punches what is near", index != -1 and await _wait_for(func() -> bool: return _lost(index) > 0.0, 60))
	await frames(130)
	check("it is gone after two seconds", images.get_images().is_empty())

	await _start()
	_use(&"afterimage", 1, 0, 1)
	var safe: Array[int] = [0]
	Input.action_press("move_left")
	await frames(30)
	release_all()
	Input.action_press("move_right")
	for n in 14:
		await physics_frame
		safe[0] += 1 if health.is_safe() else 0
	release_all()
	check("Uncommon: a turn is a safe moment", safe[0] >= 8, "%d ticks" % safe[0])

	await _start()
	_use(&"afterimage", 2, 0, 1)
	await _weave(8, 28)
	images = KiImages.of(self)
	check("Crowd of One: more stand at once", images.get_images().size() >= 3 and images.get_images().size() <= 6, "%d" % images.get_images().size())

	await _start()
	_use(&"afterimage", 2, 1, 1)
	await _weave(6, 40)
	images = KiImages.of(self)
	check("Perfect Copy: only one stands", images.get_images().size() == 1, "%d" % images.get_images().size())
	if not images.get_images().is_empty():
		spawn_tough(images.get_images()[0].place + Vector3(1.0, 0.0, 0.0))
		_blows.clear()
		check("and ends with a heavy blow", await _wait_for(func() -> bool: return not _blows.is_empty(), 300))

	await _start()
	var ability: Ability = _use(&"afterimage", 3, 0, 1)
	images = KiImages.of(self)
	ability.call("leave", FAR_AWAY)
	horde.bodies.hold(spawn_tough(FAR_AWAY + Vector3(5.0, 0.0, 0.0)), 9.0)
	await frames(3)
	ability.call("leave", FAR_AWAY + Vector3(10.0, 0.0, 0.0))
	check("Epic: the last image dashes through the crowd to the new one", await _wait_for(func() -> bool: return _lost(0) > 0.0, 40))
	await frames(20)
	check("and fades", images.get_images().size() == 1)

	for id: StringName in [&"flurry", &"fireball", &"cleave", &"telekinetic_grasp"]:
		await _start()
		ability = _use(&"afterimage", 4, 0, 1)
		_use(id, 0, 0, 1)
		images = KiImages.of(self)
		ability.call("leave", FAR_AWAY)
		images.get_images()[0].damage = 0.0
		await _hold_crowd(OPEN_GROUND + Vector3(0.0, 0.0, -1.6), 4, 0.6)
		for n in 5:
			horde.bodies.hold(spawn_tough(FAR_AWAY + Vector3(0.0, 0.0, -1.4) + _around(n, 5, 0.6)), 9.0)
		check("Many Bodies: the image repeats %s" % id, await _wait_for(func() -> bool:
			for n in range(4, 9):
				if _lost(n) > 0.0 or horde.agents.body_flags[n] & HordeBodies.Flag.HANGING:
					return true
			return false, 200))
	check("the player stands where they stood", player.global_position.distance_to(OPEN_GROUND) < 3.0)


func _test_never_there() -> void:
	section("Never There")
	await _start()
	_use(&"afterimage", 5, 0, 1)
	health.invulnerable = false
	await frames(3)
	health.set("_blocked_until_tick", 0)
	spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -2.0))
	horde.bodies.hold(0, 9.0)
	await frames(2)
	var before: float = health.get_current_health()
	var place: Vector3 = player.global_position
	health.take_damage(50.0)
	await frames(15)
	check("the blow hurts nobody", health.get_current_health() >= before)
	check("the player slips away", player.global_position.distance_to(place) > 2.0, "%.1f m" % player.global_position.distance_to(place))
	check("the attacker takes a heavy blow", _lost(0) > 0.0 and _blows.size() == 1)
	health.set("_blocked_until_tick", 0)
	health.set("_safe_until_tick", 0)
	health.take_damage(5.0)
	check("the next blow lands", health.get_current_health() < before)
	health.invulnerable = true
