extends "res://tests/aegis_harness.gd"
## Tests the Aegis school: the barrier, answers, the break, the hooks that
## Fusions use, the passives, and the five abilities at every tier and form.
## The classes are in test_aegis_classes.gd.
## Run with: tests/run_all.sh aegis


func _run_tests() -> void:
	_listen()
	await _test_barrier()
	await _test_answer()
	await _test_break()
	await _test_hooks()
	await _test_passives()
	await _test_real_strikes()
	await _test_shield_throw()
	await _test_guardians()
	await _test_bastion()
	await _test_retribution()
	await _test_mirror()


func _test_barrier() -> void:
	section("The barrier")
	await _begin()
	check("without Aegis there is none", not barrier.is_active())
	var before: float = health.get_current_health()
	_blow(-1, 6.0)
	check("and a blow reaches health", health.get_current_health() < before)
	_use(&"shield_throw", 0, 0, 1)
	await frames(2)
	check("with one Aegis ability there is", barrier.is_up() and barrier.get_share() >= 0.99)
	check("it holds 30, 1 more for each mastery and half of that for Fortitude", is_equal_approx(barrier.get_full(), 30.0 + barrier.get_mastery() + 0.5 * player.stats.get_points(PlayerStats.Attribute.FORTITUDE)), "%.0f" % barrier.get_full())

	before = health.get_current_health()
	health.set("_safe_until_tick", 0)
	health.take_damage(6.0)
	check("a blow wears it and not health", health.get_current_health() == before and barrier.get_share() < 0.9)
	var share: float = barrier.get_share()
	health.take_damage(6.0)
	check("the player is safe for a moment after", barrier.get_share() == share)
	_fresh_barrier()
	_blow(-1, 0.01)
	check("the weakest blow takes a twentieth", is_equal_approx(barrier.get_share(), 0.95), "%.3f" % barrier.get_share())
	_fresh_barrier()
	var blows: int = 0
	while barrier.is_up() and blows < 40:
		_blow(-1, 0.01)
		blows += 1
	check("twenty of them always break it", blows == 20, "%d" % blows)

	_fresh_barrier()
	before = health.get_current_health()
	_blow(-1, barrier.get_full() + 10.0)
	check("what is too much for it reaches health", is_equal_approx(before - health.get_current_health(), 10.0), "%.1f" % (before - health.get_current_health()))
	check("and it is broken", barrier.is_broken())

	_fresh_barrier()
	_blow(-1, 15.0)
	await frames(160)
	check("it does not fill in the first three seconds", barrier.get_share() < 0.7)
	await frames(390)
	check("it is full six seconds later", barrier.get_share() >= 0.99, "%.2f" % barrier.get_share())

	_fresh_barrier()
	_blow(-1, 25.0)
	var start: float = barrier.get_current()
	for n in 90:
		barrier.restore(50.0)
		await physics_frame
	var added: float = (barrier.get_current() - start) / barrier.get_full()
	check("other refills add 3% a second at most", added > 0.03 and added < 0.08, "%.1f%% in 1.5 s" % (added * 100.0))


func _test_answer() -> void:
	section("The answer")
	await _begin()
	_use(&"mirror_ward", 0, 0, 1)
	remove_abilities()
	TrainingBuild.set_class(player, &"bulwark", 0)
	player.traits.remove(&"count_of_five")
	await frames(2)
	var far: int = _stand(Vector3(0.0, 0.0, -10.0))
	var near: int = _stand(Vector3(4.0, 0.0, 0.0))
	var plain: int = _stand(Vector3(-4.0, 0.0, 0.0))
	await frames(2)
	_brand(near)
	_blow(far)
	await frames(3)
	var full: float = _lost(far)
	check("whoever strikes takes the answer, however far", full >= 10.0, "%.1f" % full)
	check("and is Branded", horde.status.has(far, Status.Kind.BRANDED))
	check("another Branded enemy takes half", is_equal_approx(_lost(near), full * 0.5), "%.1f" % _lost(near))
	check("the others take nothing and are not Branded", _lost(plain) == 0.0 and not horde.status.has(plain, Status.Kind.BRANDED))

	await _begin(&"bulwark", 0)
	for n in 30:
		_brand(_stand(_around(n, 30, 5.0)))
	await frames(2)
	_blow(0)
	await frames(3)
	check("the half reaches twenty at most", _count_hurt() == 21, "%d" % _count_hurt())

	await _begin(&"bulwark", 0)
	var boss: BigEnemy = _add_boss(player.global_position + Vector3(0.0, 0.0, -6.0))
	await frames(2)
	var had: float = boss.health.get_current_health()
	EnemyAttacks.strike_player(boss.get_node("Brain") if boss.has_node("Brain") else boss, player, 6.0)
	await frames(3)
	var is_found: bool = not _landed.is_empty() and _landed[-1].striker != null and _landed[-1].striker.get_boss() == boss
	check("a boss's blow is known as its own", is_found)
	check("a boss is Branded and answered", boss.status.has(Status.Kind.BRANDED) and boss.health.get_current_health() < had)
	check("its blow counts as heavy", is_found and _landed[-1].is_heavy)
	boss.free()


func _test_break() -> void:
	section("The break")
	await _begin(&"bulwark", 0)
	var near: int = _stand(Vector3(3.0, 0.0, 0.0))
	var far: int = _stand(Vector3(0.0, 0.0, 9.0))
	await frames(2)
	_blow(-1, barrier.get_full() + 5.0)
	health.heal(100000.0)
	await frames(3)
	check("the pieces hurt and Brand everyone within 4 m", _lost(near) > 0.0 and horde.status.has(near, Status.Kind.BRANDED))
	check("and nobody further away", _lost(far) == 0.0)
	check("light enemies are thrown", horde.agents.body_flags[near] & (HordeBodies.Flag.FLYING | HordeBodies.Flag.DOWN) != 0)
	check("whoever listens is told", _breaks.size() == 1 and _breaks[0].pieces >= 4)
	var before: float = _lost(far)
	_blow(far)
	await frames(3)
	check("while Broken blows are not answered", _lost(far) == before)
	check("and reach health", _landed[-1].landing == AegisBlow.Landing.HEALTH)
	check("nothing restores it", barrier.restore(10.0) == 0.0 and barrier.get_current() == 0.0)
	await frames(270)
	check("after four and a half seconds it is still gone", barrier.is_broken())
	for n in 6:
		_blow(-1, 0.01)
		await frames(6)
	check("after five it is back at a third, even under blows", barrier.is_up() and barrier.get_share() < 0.36, "%.2f" % barrier.get_share())


func _test_hooks() -> void:
	section("Hooks for Fusions")
	await _begin(&"bulwark", 0)
	var index: int = _stand(Vector3(2.0, 0.0, 0.0))
	await frames(2)
	var taken: Array[int] = [0]
	var take: Callable = func(broken: BarrierBreak) -> bool:
		taken[0] = broken.pieces
		return true
	barrier.piece_takers.append(take)
	barrier.break_now(&"test")
	await frames(3)
	check("a taker gets the pieces in place of the burst", taken[0] >= 4 and _lost(index) == 0.0)
	check("a skill that breaks it is named", _breaks[-1].source == &"test" and _breaks[-1].share_left > 0.9)
	barrier.shorten_broken(10.0)
	check("Broken can be shortened to three seconds in all", barrier.get_broken_left() > 2.8, "%.1f s left" % barrier.get_broken_left())
	check("it cannot be broken twice", barrier.break_now(&"test") == null)
	barrier.piece_takers.erase(take)

	await _begin(&"bulwark", 0)
	index = _stand(Vector3(2.0, 0.0, 0.0))
	var other: int = _stand(Vector3(-5.0, 0.0, 0.0))
	await frames(2)
	var aim: Callable = func(_blow_taken: AegisBlow) -> Foe: return Foe.from_swarm(horde, other)
	var shape: Callable = func(hit: HitInfo, _foe: Foe) -> void: hit.damage *= 3.0
	aegis.answer_aimers.append(aim)
	aegis.answer_shapers.append(shape)
	_blow(index)
	await frames(3)
	check("an answer can be sent at somebody else and changed", _lost(index) == 0.0 and _lost(other) >= 30.0, "%.0f" % _lost(other))
	aegis.answer_aimers.erase(aim)
	aegis.answer_shapers.erase(shape)

	await _begin(&"bulwark", 0)
	var free_catch: Callable = func(blow: AegisBlow) -> bool:
		blow.is_free_catch = true
		return true
	barrier.catchers.append(free_catch)
	for n in 5:
		_blow(-1)
	check("a catcher may be freed from the rule of the next blow", barrier.get_share() >= 0.99)
	barrier.catchers.erase(free_catch)
	aegis.answer_as_blow(Foe.from_swarm(horde, 0)) if horde.get_count() > 0 else null
	barrier.hold(5.0)
	for n in 30:
		_blow(-1)
	check("a held barrier drains but does not break", barrier.is_up() and barrier.get_share() < 0.05)
	await frames(2)


func _test_passives() -> void:
	section("Aegis passives")
	await _begin(&"bulwark", 0)
	give(&"friendly_fire")
	await frames(3)
	var striker: int = _stand(Vector3(3.0, 0.0, 0.0))
	var beside: int = _stand(Vector3(4.2, 0.0, 0.0))
	var away: int = _stand(Vector3(-4.0, 0.0, 0.0))
	await frames(2)
	_blow(striker)
	await frames(3)
	check("Friendly Fire: the blow of one without a Brand is its own", _lost(beside) == 0.0)
	_blow(striker)
	await frames(3)
	check("the blow of a Branded one hits those beside it", _lost(beside) > 0.0 and _lost(away) == 0.0)

	await _begin(&"bulwark", 0)
	give(&"first_blow")
	await frames(20)
	var far: int = _stand(Vector3(5.5, 0.0, 0.0))
	await frames(2)
	_blow(-1)
	await frames(3)
	check("First Blow: the first throws all within 6 m", horde.agents.body_flags[far] & HordeBodies.Flag.FLYING != 0)
	var after_first: float = _lost(far)
	_blow(-1)
	await frames(3)
	check("the second does not", _lost(far) == after_first)

	await _begin(&"bulwark", 0)
	give(&"out_through_the_gap")
	await frames(3)
	var crowd: PlayerCrowdPush = player.get_node("CrowdPush")
	barrier.break_now(&"test", false)
	await frames(2)
	_stand(Vector3(1.2, 0.0, 0.0))
	await frames(3)
	check("Through the Gap: the crowd lets the player through", not crowd.ignored_by.is_empty())
	check("and whoever is passed is Branded", _count_branded() == 1)
	await frames(130)
	check("for two seconds", crowd.ignored_by.is_empty())


func _test_real_strikes() -> void:
	section("Blows of the real swarm")
	await _begin(&"bulwark", 0)
	for n in 12:
		spawn_tough(player.global_position + _around(n, 12, 1.4))
	await _wait_for(func() -> bool: return _landed.size() >= 3, 240)
	await frames(3)
	var known: int = _landed.filter(func(blow: AegisBlow) -> bool: return blow.striker != null).size()
	check("they reach the barrier, each with its striker", _landed.size() >= 3 and known == _landed.size(), "%d of %d" % [known, _landed.size()])
	check("the strikers feel it", _count_hurt() >= 1 and _count_branded() >= 1, "%d hurt, %d Branded" % [_count_hurt(), _count_branded()])
	var died: Array[int] = [0]
	var note: Callable = func(_broken: BarrierBreak) -> void: died[0] += 1
	barrier.broke.connect(note)
	await _wait_for(func() -> bool: return died[0] > 0, 900)
	barrier.broke.disconnect(note)
	check("in a crowd it breaks within a while", died[0] == 1)


func _test_shield_throw() -> void:
	section("Shield Throw")
	await _begin()
	for n in 3:
		_stand(Vector3(0.0, 0.0, -5.0 - n * 2.5))
	_stand(Vector3(0.0, 0.0, -2.5))
	await frames(2)
	var ability: Ability = _use(&"shield_throw", 0, 0, 1)
	await frames(75)
	check("it strikes three, and Brands them", _count_hurt() == 3 and _count_branded() == 3, "%d hurt" % _count_hurt())
	var before: float = _sum_lost()
	await frames(260)
	check("it goes on throwing", _sum_lost() > before * 2.5, "%.0f after 1 throw, %.0f later" % [before, _sum_lost()])

	await _begin()
	for n in 6:
		_stand(Vector3(0.0, 0.0, -2.0 - n * 1.6))
	await frames(2)
	_use(&"shield_throw", 1, 0, 1)
	await _wait_for(func() -> bool: return not _find_all("ThrownShield").is_empty(), 60)
	await _wait_for(func() -> bool: return _find_all("ThrownShield").is_empty(), 90)
	check("Coming Home: the way back hurts too", _sum_lost() >= 45.0, "%.0f" % _sum_lost())

	await _begin()
	for n in 9:
		_stand(_around(n, 9, 6.0))
	await frames(2)
	_use(&"shield_throw", 2, 0, 1)
	await _wait_for(func() -> bool: return _count_hurt() >= 5, 120)
	check("Ricochet: one throw reaches five", _count_hurt() >= 5, "%d" % _count_hurt())

	await _begin()
	for n in 8:
		spawn_tough(player.global_position + Vector3(-1.2 + 0.35 * n, 0.0, -4.0))
	await frames(2)
	_use(&"shield_throw", 2, 1, 1)
	await _wait_for(func() -> bool: return not _find_all("ThrownShield").is_empty(), 60)
	await frames(45)
	var furthest: float = 0.0
	for index in horde.get_count():
		furthest = maxf(furthest, player.global_position.z - horde.agents.positions[index].z)
	check("Great Shield: it carries a row of bodies along", furthest > 8.0, "%.1f m" % furthest)

	await _begin()
	_stand(Vector3(0.0, 0.0, -6.0))
	await frames(2)
	ability = _use(&"shield_throw", 3, 0, 1)
	await _wait_for(func() -> bool: return not _find_all("ThrownShield").is_empty(), 60)
	for n in 12:
		_blow(-1, 0.01)
	await _wait_for(func() -> bool: return _find_all("ThrownShield").is_empty(), 90)
	await _wait_for(func() -> bool: return not _find_all("ThrownShield").is_empty(), 120)
	var thrown: Array[Node] = _find_all("ThrownShield")
	check("The Shield Remembers: twelve blows make it three times as big", not thrown.is_empty() and (thrown[0] as ThrownShield).size > 2.9)

	await _begin()
	var brute: int = _spawn_brute(player.global_position + Vector3(0.0, 0.0, -7.0))
	horde.bodies.hold(brute, 9.0)
	for n in 6:
		_stand(Vector3(0.0, 0.0, -7.0) + _around(n, 6, 3.0))
	ability = _use(&"shield_throw", 4, 0, 1)
	ability.set("_throws", 4)
	await _wait_for(func() -> bool: return _count_branded() >= 7, 90)
	check("Skyfall: it lands on the toughest and Brands all within 5 m", _count_branded() >= 7 and _lost(brute) > 50.0, "%d Branded" % _count_branded())


func _sum_lost() -> float:
	var sum: float = 0.0
	for index in horde.get_count():
		sum += _lost(index)
	return sum


func _test_guardians() -> void:
	section("Guardian Shields")
	await _begin()
	for n in 6:
		_stand(_around(n, 6, 1.9))
	await frames(2)
	var ability: Ability = _use(&"guardian_shields", 0, 0, 1)
	await frames(150)
	check("they bash everyone they meet", _count_hurt() == 6)
	await _begin()
	ability = _use(&"guardian_shields", 1, 0, 1)
	await frames(10)
	var ahead: int = _stand(Vector3(3.4, 0.0, 0.0))
	await frames(2)
	_blow(ahead)
	await frames(2)
	check("a shield catches a blow and shatters", ability.get_whole_count() == 1 and barrier.get_share() >= 0.99)
	check("its shards hit and Brand those in front", _lost(ahead) > 0.0 and horde.status.has(ahead, Status.Kind.BRANDED))
	check("the catch is told, by name", _landed[-1].landing == AegisBlow.Landing.CAUGHT and _landed[-1].catcher == &"guardian_shields")
	_blow(ahead)
	check("the next blow always goes through", ability.get_whole_count() == 1 and barrier.get_share() < 0.99)
	_blow(ahead)
	check("and so does the one after it", ability.get_whole_count() == 1)
	_blow(ahead)
	check("the third is caught again", ability.get_whole_count() == 0)
	await frames(260)
	check("they grow back in four seconds", ability.get_whole_count() == 2)

	await _begin()
	_use(&"guardian_shields", 2, 0, 1)
	Input.action_press("move_forward")
	await frames(30)
	var way: Vector3 = RiftSpots.flat(player.velocity).normalized()
	var in_front: int = 0
	for shield: Node3D in _find_all("OrbitShield"):
		if RiftSpots.flat(shield.global_position - player.global_position).normalized().dot(way) > 0.6:
			in_front += 1
	check("Phalanx: they lock in front of the running player", in_front == 2)
	release_all()

	await _begin()
	_use(&"guardian_shields", 2, 1, 1)
	for n in 6:
		_stand(_around(n, 6, 5.0))
	await frames(160)
	check("Satellites: they reach everyone at 5 m", _count_hurt() >= 5, "%d" % _count_hurt())

	await _begin()
	_use(&"guardian_shields", 3, 0, 1)
	await frames(5)
	for n in 3:
		var target: int = _stand(Vector3(4.0, 0.0, 0.0))
		await frames(2)
		(player.get_node("Jump") as PlayerJump).request()
		await frames(8)
		var is_thrown: bool = await _wait_for(func() -> bool: return _lost(target) > 0.0, 90)
		check("Groundbreaker: jump %d ends in a ring" % (n + 1), is_thrown)
		await clear_horde()

	await _begin()
	ability = _use(&"guardian_shields", 4, 0, 1)
	for n in 16:
		spawn_tough(player.global_position + _around(n, 16, 6.5))
	await frames(80)
	check("Closing Ring: the crowd is swept to the player", _count_at(player.global_position, 3.0) >= 12 and _count_hurt() == 16, "%d near" % _count_at(player.global_position, 3.0))


func _test_bastion() -> void:
	section("Bastion")
	await _begin()
	for n in 10:
		_stand(_around(n, 10, 3.0))
	await frames(2)
	_use(&"bastion", 0, 0, 1)
	await frames(30)
	check("the slam hurts everyone in the ring", _count_hurt() == 10)
	var before: float = _sum_lost()
	_blow(0)
	await frames(3)
	check("a blow is answered against all of them", _sum_lost() - before >= 95.0, "%.0f" % (_sum_lost() - before))
	await place(player.global_position + Vector3(0.0, 0.0, 9.0))
	before = _sum_lost()
	_blow(-1)
	await frames(3)
	check("but not once the player has left it", _sum_lost() - before <= 10.0)
	check("the ring closes after four seconds", await _wait_for(func() -> bool: return _find_all("BastionRing").is_empty(), 300))

	await _begin()
	_stand(Vector3(2.0, 0.0, 0.0))
	_use(&"bastion", 1, 0, 1)
	await frames(30)
	var late: int = _stand(Vector3(0.0, 0.0, 3.0))
	await frames(12)
	check("Over the Line: whoever steps in is Branded", horde.status.has(late, Status.Kind.BRANDED))

	for form in 2:
		await _begin()
		_stand(Vector3(2.0, 0.0, 0.0))
		_use(&"bastion", 2, form, 1)
		await frames(30)
		var ring: BastionRing = _find_all("BastionRing")[0]
		if form == 0:
			var walker: int = spawn_tough(player.global_position + Vector3(0.0, 0.0, 4.0))
			await frames(12)
			check("Citadel: far larger, and slow inside", ring.radius > 6.0 and horde.agents.move_scales[walker] < 0.7)
		else:
			await place(player.global_position + Vector3(0.0, 0.0, 6.0))
			await frames(2)
			check("Marching Order: smaller, and it comes along", ring.radius < 3.5 and ring.holds_player())

	await _begin()
	_stand(Vector3(2.0, 0.0, 0.0))
	_use(&"bastion", 3, 0, 1)
	await frames(30)
	for n in 10:
		_blow(-1, 0.01)
		await frames(2)
	var towers: BastionRing = _find_all("BastionRing")[0]
	check("Tower Shields: eight at most", towers.get_tower_count() == 8, "%d" % towers.get_tower_count())
	var outside: int = _stand(towers.global_position + Vector3(0.0, 0.0, -1.0) * (towers.radius + 1.5) - player.global_position)
	check("they fall on who stands outside", await _wait_for(func() -> bool: return _lost(outside) > 0.0, 330))

	await _begin()
	_stand(Vector3(2.0, 0.0, 0.0))
	_use(&"bastion", 4, 1, 1)
	var edge: int = _stand(Vector3(0.0, 0.0, 5.5))
	var before_keep: float = health.get_current_health()
	check("Falling Keep: it crushes everyone within 7 m", await _wait_for(func() -> bool: return _lost(edge) > 50.0, 360), "%.0f" % _lost(edge))
	check("and leaves the player unharmed", health.get_current_health() == before_keep)

	await _begin()
	_stand(Vector3(2.0, 0.0, 0.0))
	_use(&"bastion", 5, 0, 1)
	await frames(400)
	var fortress: Array[Node] = _find_all("BastionRing")
	check("Walking Fortress: the ring does not end", fortress.size() == 1 and (fortress[0] as BastionRing).left > 0.0)
	var topples: Array[int] = [0]
	(fortress[0] as BastionRing).toppled.connect(func(count: int) -> void: topples[0] = count)
	var has_kept: bool = false
	for n in 40:
		_blow(-1, 0.01)
		health.heal(100.0)
		if barrier.is_broken():
			_fresh_barrier()
		await frames(3)
		has_kept = has_kept or not _find_all("FallingKeep").is_empty()
	check("the towers fall each time eight stand", topples[0] >= 4, "%d times" % topples[0])
	check("and a keep every fourth time", has_kept)


func _test_retribution() -> void:
	section("Retribution")
	await _begin()
	var brute: int = _spawn_brute(player.global_position + Vector3(0.0, 0.0, -6.0))
	horde.bodies.hold(brute, 30.0)
	_stand(Vector3(3.0, 0.0, 0.0))
	await frames(2)
	_use(&"retribution", 0, 0, 1)
	await frames(60)
	check("a hammer falls on the toughest", _lost(brute) >= 20.0 and _count_hurt() == 1, "%.0f" % _lost(brute))
	var one: float = _lost(brute)
	for n in 9:
		_blow(-1, 0.01)
	await frames(270)
	check("six fall after many blows", is_equal_approx(_lost(brute), one * 7.0), "%.0f" % (_lost(brute) / one))
	await frames(200)
	check("and one again after none", _lost(brute) <= one * 8.01)

	await _begin()
	brute = _spawn_brute(player.global_position + Vector3(0.0, 0.0, -6.0))
	horde.bodies.hold(brute, 30.0)
	_stand(Vector3(2.0, 0.0, -6.0))
	await frames(2)
	var ability: Ability = _use(&"retribution", 2, 0, 1)
	for n in 3:
		_blow(-1, 0.01)
	await frames(60)
	check("Eye for an Eye: one blow, half again as hard as four", is_equal_approx(_lost(brute), one * 6.0), "%.0f" % _lost(brute))
	check("it Brands those around", _count_branded() == 2)

	await _begin()
	for n in 6:
		_brand(_stand(_around(n, 6, 6.0)))
	ability = _use(&"retribution", 2, 1, 1)
	for n in 5:
		_blow(-1, 0.01)
	await frames(3)
	for index in horde.get_count():
		horde.agents.healths[index] = TOUGH
	await frames(90)
	check("Judgment: six hammers for six Branded enemies", _count_hurt() == 6, "%d" % _count_hurt())

	await _begin()
	brute = _spawn_brute(player.global_position + Vector3(0.0, 0.0, -6.0))
	horde.bodies.hold(brute, 30.0)
	ability = _use(&"retribution", 3, 0, 1)
	ability.set("_cooldown_left", 0.3)
	_blow(brute, 0.01)
	check("a blow of a heavy enemy counts as three", barrier.blow_weight - int(ability.get("_seen")) == 3)

	await _begin()
	var boss: BigEnemy = _add_boss(player.global_position + Vector3(0.0, 0.0, -7.0))
	await frames(2)
	ability = _use(&"retribution", 4, 0, 12)
	ability.set("_cooldown_left", 99.0)
	ability.set("_sentence_wait", 0.0)
	await frames(4)
	var hammer: TheSentence = _find_all("TheSentence")[0]
	for n in 14:
		_blow(-1, 0.01)
		health.heal(100.0)
	check("The Sentence grows with each blow", hammer.get_blows() == 14)
	await _wait_for(func() -> bool: return _find_all("TheSentence").is_empty(), 330)
	var had: float = boss.health.get_current_health()
	await frames(20)
	var share: float = (had - boss.health.get_current_health()) / boss.health.max_health
	check("it falls, and takes a tenth of a boss at most", share > 0.02 and share <= 0.101, "%.1f%%" % (share * 100.0))
	boss.free()

	await _begin()
	for n in 34:
		_brand(_stand(_around(n, 34, 9.0)))
	ability = _use(&"retribution", 5, 0, 1)
	ability.set("_cooldown_left", 99.0)
	ability.set("_sentence_wait", 99.0)
	await frames(2)
	barrier.break_now(&"test", false)
	await frames(100)
	check("Day of Reckoning: a hammer for each of thirty", _count_hurt() >= 28, "%d" % _count_hurt())
	var after: float = _sum_lost()
	_fresh_barrier()
	barrier.break_now(&"test", false)
	await frames(60)
	check("not again within twenty seconds", _sum_lost() == after)


func _test_mirror() -> void:
	section("Mirror Ward")
	await _begin()
	var striker: int = _stand(Vector3(0.0, 0.0, -3.0))
	var behind: int = _stand(Vector3(0.0, 0.0, -7.0))
	var other_side: int = _stand(Vector3(0.0, 0.0, 6.0))
	await frames(2)
	_use(&"mirror_ward", 0, 0, 1)
	await frames(10)
	_blow(striker)
	check("the mirror catches a blow from its side", _landed.size() == 0 and barrier.get_share() >= 0.99)
	await frames(60)
	check("the reflection hits the striker and those behind it", _lost(striker) > 0.0 and _lost(behind) > 0.0)
	_blow(striker)
	check("the next blow goes through", barrier.get_share() < 0.99)
	var share: float = barrier.get_share()
	_blow(other_side)
	check("nothing is caught from the other side", barrier.get_share() < share)

	await _begin()
	striker = _stand(Vector3(0.0, 0.0, -3.0))
	var brute: int = _spawn_brute(player.global_position + Vector3(0.0, 0.0, -5.0))
	horde.bodies.hold(brute, 9.0)
	await frames(2)
	_use(&"mirror_ward", 1, 0, 1)
	await frames(10)
	_blow(striker, 6.0, EnemyAttacks.Style.SHOT)
	await frames(2)
	var copies: Array[AegisReflections.Copy] = AegisReflections.of(self).get_copies()
	check("In Kind: a shot flies back as a shot", copies.size() == 1 and copies[0].is_shot)
	_blow(striker)
	var before: float = _lost(striker)
	_blow(striker, 6.0, EnemyAttacks.Style.CLEAVE)
	await frames(2)
	check("a cleave comes back as a cleave", _lost(striker) > before + 10.0)
	check("a heavy enemy's reflection is worth three", AegisReflections.get_worth(Foe.from_swarm(horde, brute), horde) == 3.0)

	await _begin()
	_stand(Vector3(0.0, 0.0, -3.0))
	other_side = _stand(Vector3(0.0, 0.0, 6.0))
	_use(&"mirror_ward", 2, 0, 1)
	await frames(10)
	_blow(other_side)
	check("Twin Mirrors: the back is covered too", barrier.get_share() >= 0.99)

	await _begin()
	striker = _stand(Vector3(0.0, 0.0, -3.0))
	_use(&"mirror_ward", 2, 1, 1)
	await frames(10)
	_blow(striker)
	await frames(2)
	copies = AegisReflections.of(self).get_copies()
	check("Dark Glass: twice the size, and it throws", copies.size() == 1 and copies[0].size >= 2.0 and copies[0].hit.throws)

	await _begin()
	_stand(Vector3(0.0, 0.0, -11.0))
	_use(&"mirror_ward", 3, 0, 1)
	await frames(10)
	var mirror: WardMirror = _find_all("WardMirror")[0]
	check("The Other Side: an unused mirror stays", await _wait_for(func() -> bool: return is_instance_valid(mirror) and mirror.is_standing, 240))
	await place(mirror.global_position + Vector3(0.0, 0.0, 1.5))
	Input.action_press("move_forward")
	check("running through it sends the player's own reflection", await _wait_for(func() -> bool: return not AegisReflections.of(self).get_copies().is_empty(), 60))
	release_all()

	await _begin()
	for n in 8:
		_stand(Vector3(0.0, 0.0, -7.0) + _around(n, 8, 1.6))
	striker = _stand(Vector3(0.0, 0.0, -2.0))
	_use(&"mirror_ward", 4, 0, 1)
	await frames(10)
	check("Hall of Mirrors: four stand around the group", AegisReflections.of(self).hall.size() == 4)
	_blow(striker)
	await frames(2)
	copies = AegisReflections.of(self).get_copies()
	var runner: AegisReflections.Copy = copies[0]
	check("a reflection comes out of another mirror, three times at most", await _wait_for(func() -> bool: return runner.passes < 3, 120) and runner.passes >= 0, "%d left" % runner.passes)
	for n in 12:
		AegisReflections.of(self).send(player.global_position, Vector3.FORWARD, _make_hit(1.0))
	check("eight at once at most", AegisReflections.of(self).get_copies().size() <= 8)
