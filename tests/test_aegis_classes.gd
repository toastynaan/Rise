extends "res://tests/aegis_harness.gd"
## Tests the Bulwark and the Vanguard: every class step, both class skills and
## Shield Surf. The rest of the school is in test_aegis.gd.
## Run with: tests/run_all.sh aegis_classes


func _run_tests() -> void:
	_listen()
	await _test_count_of_five()
	await _test_shared_verdict()
	await _test_stand_fast()
	await _test_human_shield()
	await _test_challenge()
	await _test_bowl_over()
	await _test_fresh_guard()
	await _test_headlong()
	await _test_battering_ram()
	await _test_long_charge()
	await _test_shield_surf()
	await _test_pressed_in()


func _test_count_of_five() -> void:
	section("Count of Five")
	await _begin(&"bulwark", 0)
	var index: int = -1
	for round_number in 2:
		await clear_horde()
		index = _stand(Vector3(4.0, 0.0, 0.0))
		await frames(2)
		var before: float = _lost(index)
		for n in 4:
			_blow(-1, 0.01)
			await frames(3)
		check("four blows do nothing", _lost(index) == before)
		_blow(-1, 0.01)
		await frames(3)
		check("the fifth sends a wave of 5 m", _lost(index) > before)
	for n in 4:
		_blow(-1, 0.01)
	await frames(3)
	await clear_horde()
	index = _stand(Vector3(4.0, 0.0, 0.0))
	await frames(2)
	var held: float = _lost(index)
	barrier.break_now(&"test", false)
	await frames(3)
	_fresh_barrier()
	_blow(-1, 0.01)
	await frames(3)
	check("a break starts the count again", _lost(index) == held)

	await _begin(&"bulwark", 3)
	index = _stand(Vector3(4.5, 0.0, 0.0))
	await frames(2)
	for n in 4:
		_blow(-1, 0.01)
	await frames(3)
	barrier.break_now(&"test", false)
	await frames(3)
	_blow(index, 0.01)
	await frames(3)
	check("Still Standing: it survives a break, and blows are answered while Broken", _lost(index) >= 30.0, "%.0f" % _lost(index))


func _test_shared_verdict() -> void:
	section("Shared Verdict")
	await _begin(&"bulwark", 1)
	var branded: int = _stand(Vector3(6.0, 0.0, 0.0))
	var plain: int = _stand(Vector3(-6.0, 0.0, 0.0))
	await frames(2)
	_brand(branded)
	for index in [branded, plain]:
		horde.damage_agent(index, _make_hit(1.0), Vector3.RIGHT)
	await frames(3)
	check("a hit of another school on a Branded enemy is answered", _lost(branded) > 10.0 and _lost(plain) == 1.0)
	var before: float = _lost(branded)
	horde.damage_agent(branded, _make_hit(1.0, Schools.School.AEGIS), Vector3.RIGHT)
	await frames(3)
	check("one of Aegis is not", _lost(branded) == before + 1.0)
	await frames(60)
	before = _lost(branded)
	for n in 30:
		horde.damage_agent(branded, _make_hit(1.0), Vector3.RIGHT)
	await frames(3)
	check("five a second at most", _lost(branded) - before - 30.0 <= 5.0 * 13.0, "%.0f" % (_lost(branded) - before - 30.0))


func _test_stand_fast() -> void:
	section("Stand Fast")
	await _begin(&"bulwark", 2)
	for n in 5:
		_stand(_around(n, 5, 1.2))
	await frames(4)
	var from: Vector3 = player.global_position
	_blow(-1, 0.01)
	await frames(3)
	check("a blow is answered against everyone who touches", _count_hurt() == 5, "%d" % _count_hurt())
	for n in 40:
		spawn_tough(from + Vector3(1.0 + 0.03 * n, 0.0, 0.4))
	await frames(60)
	check("the crowd cannot push the player", player.global_position.distance_to(from) < 0.15, "%.2f m" % player.global_position.distance_to(from))


func _test_human_shield() -> void:
	section("Human Shield")
	await _begin(&"bulwark", 5)
	for n in 12:
		_brand(_stand(_around(n, 12, 5.0)))
	await frames(2)
	barrier.break_now(&"test", false)
	await frames(3)
	var branded: int = _count_branded()
	for n in 20:
		_blow(-1, 0.5)
	await frames(3)
	var diverted: int = _landed.filter(func(blow: AegisBlow) -> bool: return blow.landing == AegisBlow.Landing.DIVERTED).size()
	check("every second blow lands on a Branded enemy, eight at most", diverted == 8, "%d of 20" % diverted)
	check("and uses up its Brand", _count_branded() == branded - 8, "%d of %d left" % [_count_branded(), branded])


func _test_challenge() -> void:
	section("Challenge")
	for n in 3:
		await _begin(&"bulwark", 0)
		var far: int = spawn_tough(player.global_position + Vector3(12.0, 0.0, 0.0))
		var beyond: int = _stand(Vector3(0.0, 0.0, 17.0))
		await frames(5)
		player.skills.press(PRIMARY)
		await frames(3)
		check("everyone within 14 m is Branded", horde.status.has(far, Status.Kind.BRANDED) and not horde.status.has(beyond, Status.Kind.BRANDED))
		check("and rushes at double speed", horde.agents.move_scales[far] >= 1.9)
		for i in 25:
			_blow(-1, 5.0)
		check("the barrier cannot break", barrier.is_up())
		var near: int = _stand(Vector3(0.0, 0.0, 6.0))
		await frames(170)
		check("then it breaks in a wave", await _wait_for(func() -> bool: return barrier.is_broken(), 30) and _lost(near) > 90.0, "%.0f" % _lost(near))
	await _begin(&"bulwark", 0)
	barrier.break_now(&"test", false)
	var weak: int = _stand(Vector3(0.0, 0.0, 6.0))
	await frames(3)
	player.skills.press(PRIMARY)
	await frames(190)
	check("while Broken the wave is half as strong", _lost(weak) > 10.0 and _lost(weak) < 25.0, "%.0f" % _lost(weak))
	await _begin(&"bulwark", 4)
	player.skills.press(PRIMARY)
	await frames(178)
	var wide: int = _stand(Vector3(0.0, 0.0, 12.0))
	var close: int = _stand(Vector3(3.0, 0.0, 0.0))
	await frames(60)
	check("Three Times Over: three waves, each wider", _lost(wide) > 20.0 and _lost(close) > _lost(wide) * 2.0, "%.0f and %.0f" % [_lost(close), _lost(wide)])


## Runs forward for so many ticks.
func _run_forward(ticks: int) -> void:
	Input.action_press("move_forward")
	await frames(ticks)
	release_all()


func _line_ahead(count: int, gap: float, heavy: bool = false) -> void:
	var way: Vector3 = SkillAim.get_flat_direction(player)
	for n in count:
		var at: Vector3 = player.global_position + way * (3.0 + n * gap)
		horde.bodies.hold(_spawn_brute(at) if heavy else spawn_tough(at), 9.0)
	await frames(2)


func _test_bowl_over() -> void:
	section("Bowl Over")
	await _begin(&"vanguard", 0)
	await _line_ahead(4, 2.0)
	health.invulnerable = true
	var before: float = barrier.get_current()
	await _run_forward(90)
	check("the player runs through four, hurts and Brands them", _count_hurt() == 4 and _count_branded() == 4, "%d" % _count_hurt())
	check("each costs 1% of the barrier", before - barrier.get_current() >= -0.01 and barrier.get_share() > 0.9)
	await _begin(&"vanguard", 0)
	await _line_ahead(3, 2.0)
	health.invulnerable = true
	barrier.spend(barrier.get_full() * 0.7)
	barrier.set("_calm", -10.0)
	await _run_forward(60)
	check("under half it does nothing", _count_hurt() == 0)
	await _begin(&"vanguard", 3)
	await _line_ahead(3, 2.0)
	health.invulnerable = true
	barrier.spend(barrier.get_full() * 0.7)
	barrier.set("_calm", -10.0)
	await _run_forward(60)
	check("No Way Around: any barrier will do", _count_hurt() >= 2)
	await _begin(&"vanguard", 3)
	await _line_ahead(1, 2.0, true)
	health.invulnerable = true
	await _run_forward(50)
	check("and above half heavy enemies are moved", _count_hurt() == 1)


func _test_fresh_guard() -> void:
	section("Fresh Guard")
	await _begin(&"vanguard", 1)
	var ability: Ability = _use(&"fireball", 0, 0, 1)
	_stand(Vector3(0.0, 0.0, -9.0))
	await frames(4)
	ability.set("_cooldown_left", 99.0)
	_blow(-1, 5.0)
	await _wait_for(func() -> bool: return barrier.get_share() >= 0.999, 300)
	await frames(4)
	check("a full barrier fires the other schools", float(ability.get("_cooldown_left")) < 50.0)
	ability.set("_cooldown_left", 99.0)
	_blow(-1, 5.0)
	await _wait_for(func() -> bool: return barrier.get_share() >= 0.999, 300)
	await frames(4)
	check("not twice within eight seconds", float(ability.get("_cooldown_left")) > 50.0)


func _test_headlong() -> void:
	section("Headlong")
	await _begin(&"vanguard", 2)
	for n in 100:
		_stand(RiftSpots.slot(n, 0.65))
	await frames(2)
	health.invulnerable = true
	(player.get_node("Jump") as PlayerJump).request()
	var rule: Node = player.get_node("AegisRules/Headlong")
	var bounces: int = 0
	for n in 420:
		await physics_frame
		bounces = maxi(bounces, int(rule.get("_bounces")))
	check("the player bounces five times in a row", bounces == 5, "%d" % bounces)
	check("and hurts whoever is below", _count_hurt() >= 10, "%d" % _count_hurt())


func _test_battering_ram() -> void:
	section("Battering Ram")
	for tier: int in [0, 0, 4]:
		await _begin(&"vanguard", tier)
		player.traits.remove(&"bowl_over")
		var way: Vector3 = SkillAim.get_flat_direction(player)
		for n in 90:
			spawn_tough(player.global_position + way * (3.0 + (n / 6) * 0.7) + way.cross(Vector3.UP) * (float(n % 6) - 2.5) * 0.8)
		await frames(2)
		health.invulnerable = true
		var from: Vector3 = player.global_position
		player.skills.press(PRIMARY)
		var ram: Node = player.skills.get_skill(PRIMARY)
		var most: int = 0
		for n in 125:
			await physics_frame
			most = maxi(most, ram.get_carried_count())
		var limit: int = 60 if tier == 4 else 30
		check("it gathers bodies, %d at most" % limit, most > limit * 0.5 and most <= limit, "%d" % most)
		check("carries them far and hurts them at the end", player.global_position.distance_to(from) > 8.0 and _count_hurt() >= most * 0.8, "%.0f m, %d hurt" % [player.global_position.distance_to(from), _count_hurt()])
		check("and it ends", not ram.is_charging())
	await _begin(&"vanguard", 0)
	var boss: BigEnemy = _add_boss(player.global_position + SkillAim.get_flat_direction(player) * 8.0)
	await frames(2)
	health.invulnerable = true
	var had: float = boss.health.get_current_health()
	player.skills.press(PRIMARY)
	await frames(80)
	check("a boss stops it and takes the whole hit", boss.health.get_current_health() < had - 30.0 and not player.skills.get_skill(PRIMARY).is_charging())
	boss.free()


func _test_long_charge() -> void:
	section("The Long Charge")
	await _begin(&"vanguard", 5)
	player.traits.remove(&"bowl_over")
	health.invulnerable = true
	var rule: Node = player.get_node("AegisRules/TheLongCharge")
	for way in ["move_forward", "move_right", "move_back", "move_left"]:
		release_all()
		Input.action_press(way)
		await frames(50)
	release_all()
	Input.action_press("move_forward")
	check("a shield joins each second", rule.get_count() == 3, "%d" % rule.get_count())
	var side: Vector3 = SkillAim.get_flat_direction(player).cross(Vector3.UP)
	var target: int = _stand(SkillAim.get_flat_direction(player) * 2.5 + side * 1.6)
	await frames(30)
	check("the line plows what stands beside the player", _lost(target) > 0.0)
	release_all()
	await frames(40)
	check("stopping ends it", rule.get_count() == 0)


func _test_shield_surf() -> void:
	section("Shield Surf")
	for n in 3:
		await _begin(&"bulwark" if n % 2 == 0 else &"vanguard", 0)
		player.traits.remove(&"bowl_over")
		var way: Vector3 = SkillAim.get_flat_direction(player)
		for i in 60:
			spawn_tough(player.global_position + way * (1.5 + i * 0.3) + way.cross(Vector3.UP) * (float(i % 5) - 2.0) * 0.6)
		await frames(2)
		_fresh_barrier()
		_landed.clear()
		Input.action_press("move_forward")
		player.skills.press(MOVEMENT)
		var highest: float = 0.0
		for i in 80:
			await physics_frame
			highest = maxf(highest, player.global_position.y)
		check("the player rides over their heads", highest > 1.6 and highest < 2.5, "%.1f m up" % highest)
		check("everyone ridden over is hurt and Branded", _count_hurt() >= 15 and _count_branded() >= 15, "%d" % _count_hurt())
		check("nobody on the floor struck", _landed.is_empty(), "%d" % _landed.size())
		release_all()
		await _wait_for(func() -> bool: return player.is_on_floor(), 120)
	await _begin(&"bulwark", 0)
	player.skills.press(MOVEMENT)
	await frames(25)
	(player.get_node("Input") as PlayerInput).jump_pressed.emit()
	var top: float = 0.0
	for n in 60:
		await physics_frame
		top = maxf(top, player.global_position.y)
	check("jump ends it with a high leap", top > 4.0 and not EnemyAttacks.passes_under, "%.1f m" % top)


## Two hundred enemies press in on a player who does not move: health lost
## without Aegis and with it, early and at its full height.
func _test_pressed_in() -> void:
	section("Pressed in from all sides")
	var lost: Array[float] = []
	for build in 4:
		await _begin(&"bulwark" if build > 0 else &"", 0 if build < 2 else 4)
		if build == 1:
			_use(&"guardian_shields", 0, 0, 1)
		if build >= 2:
			_use(&"guardian_shields", 3, 0, 15)
			_use(&"mirror_ward", 3, 0, 15)
			_use(&"bastion", 2, 0, 10)
		health.invulnerable = true
		for n in 200:
			horde.spawn(0, player.global_position + _around(n, 24, 2.0 + n / 24 * 0.8))
			horde.agents.max_healths[n] = 400.0
			horde.agents.healths[n] = 400.0
			if build == 3:
				horde.agents.damages[n] *= 4.0
		await frames(30)
		health.invulnerable = false
		health.set_max_health(2000.0)
		health.heal(5000.0)
		_open_player()
		_fresh_barrier()
		var hurt: Array[float] = [0.0]
		var note: Callable = func(amount: float) -> void: hurt[0] += amount
		health.damaged.connect(note)
		await frames(1200)
		health.damaged.disconnect(note)
		lost.append(hurt[0])
	info("health lost in 20 s: %.0f with nothing, %.0f early, %.0f late, %.0f late against blows four times as hard" % lost)
	check("early Aegis helps, and does not keep the player safe", lost[1] < lost[0] * 0.85 and lost[1] > lost[0] * 0.2)
	check("late it still lets blows through", lost[3] > 100.0)
