extends "res://tests/test_harness.gd"
## Tests for the full Necromancy design: graves, the front line, every
## ability at every tier in both forms, the passives, and each class step.
## The older basics (raising, Souls, Command) are in test_army.gd.

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const W: ArmySim.Unit = ArmySim.Unit.WARRIOR


func _run_tests() -> void:
	player.souls.trickle_interval = 0.0
	await place(OPEN_GROUND)
	await _test_graves()
	await _test_front_line()
	await _test_every_tier()
	await _test_boss()
	await _test_tiers_do_their_job()
	await _test_passives()
	await _test_necromancer()
	await _test_gravekeeper()


func _test_graves() -> void:
	section("Graves")
	var graves: Graves = Graves.find(self)
	for n in 15:
		graves.add(Vector3(-10.0 + n * 1.5, 0.0, 6.0))
	check("at most twelve graves are open", graves.count() == 12, "%d open" % graves.count())
	graves.clear()
	var warrior: Summon = army.raise(W, OPEN_GROUND + Vector3(4.0, 0.0, 0.0))
	await frames(60)
	army.hurt(warrior, 9999.0)
	await frames(2)
	check("a fallen summon leaves a grave", graves.count() == 1 and army.get_count() == 0)
	give(&"raise_warrior")
	await frames(70)
	check("the next summon climbs out of it", graves.count() == 0 and army.count_of(W) == 1)
	await _reset()


func _test_front_line() -> void:
	section("The front line")
	var with_army: float = await _walk_through(true)
	var without: float = await _walk_through(false)
	check("a line of warriors delays the crowd", with_army > without + 1.0, "%.1f m away, %.1f m without" % [with_army, without])
	await _reset()


## Walks a crowd at the player for a few seconds. Returns how far away it
## is on average.
func _walk_through(has_line: bool) -> float:
	await _kill_all()
	if has_line:
		for n in 9:
			army.raise(W, OPEN_GROUND + Vector3((n - 4) * 0.9, 0.0, -4.0))
		for summon in army.summons:
			summon.damage_scale = 0.0
			summon.health = TOUGH
			summon.max_health = TOUGH
	await frames(50)
	for n in 24:
		spawn_tough(OPEN_GROUND + Vector3((n % 8 - 3.5) * 0.8, 0.0, -9.0 - (n / 8)))
	await frames(130)
	return get_mean_distance()


func _test_every_tier() -> void:
	section("Every ability at every tier")
	for id: StringName in [&"raise_warrior", &"raise_archer", &"bone_colossus", &"raise_rogue", &"grave_eruption"]:
		var top: int = 4
		if id == &"raise_warrior" or id == &"grave_eruption":
			top = 5
		var quiet: PackedStringArray = PackedStringArray()
		for tier in top + 1:
			for form in 2:
				if tier < 2 and form == 1:
					continue
				await _reset()
				give(id, tier, form, 0)
				await frames(30)
				_spawn_crowd(24, 100000.0)
				var before: float = player.damage_log.get_totals().get(id, 0.0)
				await frames(200)
				if player.damage_log.get_totals().get(id, 0.0) <= before:
					quiet.append("%d:%d" % [tier, form])
		check("%s deals damage at every tier" % id, quiet.is_empty(), ", ".join(quiet))
	await _reset()


## A boss alone is hit by everything, and never thrown or swallowed.
func _test_boss() -> void:
	section("Against a boss")
	var missed: PackedStringArray = PackedStringArray()
	for id: StringName in [&"raise_warrior", &"raise_archer", &"bone_colossus", &"raise_rogue", &"grave_eruption"]:
		await _reset()
		var boss: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
		boss.position = OPEN_GROUND + Vector3(0.0, 0.0, -7.0)
		arena.add_child(boss)
		give(id, 4, 0, 0)
		await frames(240)
		if boss.health.get_current_health() >= boss.health.max_health:
			missed.append(id)
		if id == &"grave_eruption":
			var before: float = boss.health.get_current_health()
			SinkHole.spawn(army, boss.global_position, player.offense.make_hit(HitInfo.Kind.BLUNT, 20.0, 0.0))
			await frames(60)
			check("the Great Grave only hurts a boss", boss.health.get_current_health() < before and boss.is_alive() and boss.global_position.y > -0.5)
		boss.free()
	check("every ability reaches a boss", missed.is_empty(), ", ".join(missed))
	await _reset()


func _test_tiers_do_their_job() -> void:
	section("What the tiers add")
	give(&"raise_warrior", 4, 0, 0)
	await frames(200)
	var full: int = army.count_of(W)
	for n in 5:
		army.hurt(army.summons[n], 99999.0)
	await frames(3)
	player.loadout.get_abilities()[0].set("_rise_wait", 0.0)
	await frames(3)
	check("They Rise Again brings back all with a grave", army.count_of(W) == full, "%d of %d" % [army.count_of(W), full])
	await _reset()

	give(&"raise_warrior", 5, 0, 0)
	await frames(260)
	check("one warrior becomes the Grave Commander", army.count_kind(ArmySim.Kind.COMMANDER) == 1)
	await _reset()

	give(&"bone_colossus", 4, 1, 0)
	await frames(150)
	for grave_n in 3:
		army.graves.add(OPEN_GROUND + Vector3(grave_n * 2.0 - 2.0, 0.0, 4.0))
	var giant: Summon = army.summons[0]
	giant.health = giant.max_health * 0.3
	await frames(60)
	check("Grave Eater heals the Colossus", giant.health > giant.max_health * 0.4)
	army.hurt(giant, 999999.0)
	await frames(60)
	check("Falling Tower leaves four passing dead", _count_passing() == 4, "%d" % _count_passing())
	await _reset()

	give(&"raise_rogue", 4, 0, 0)
	horde.spawn(1, OPEN_GROUND + Vector3(0.0, 0.0, -6.0))
	horde.agents.healths[0] = TOUGH
	horde.agents.max_healths[0] = TOUGH
	var was_marked: bool = false
	var was_down: bool = false
	for n in 60:
		await frames(5)
		was_marked = was_marked or army.finger != null
		if horde.get_count() > 0:
			was_down = was_down or horde.bodies.has(0, HordeBodies.Flag.DOWN)
	check("the stab staggers a heavy enemy", was_down)
	check("Pointing Finger marks the target", was_marked)
	await _reset()

	give(&"grave_eruption", 5, 0, 0)
	_spawn_crowd(40, 100000.0)
	var ability: Ability = player.loadout.get_abilities()[0]
	ability.set("_eruptions", 4)
	var gates: int = 0
	var swallowed: int = horde.get_count()
	for n in 110:
		await frames(5)
		for child in arena.get_children():
			if child is CryptGate:
				gates = maxi(gates, _count_passing())
	check("the crypt sends out the dead", gates >= 5, "%d at once" % gates)
	check("the Great Grave swallows enemies", horde.get_count() < swallowed, "%d of %d left" % [horde.get_count(), swallowed])
	await _reset()


func _test_passives() -> void:
	section("Passives")
	give(&"worthy_dead")
	give(&"raise_warrior")
	silence_abilities()
	horde.spawn(1, OPEN_GROUND + Vector3(3.0, 0.0, 0.0))
	await _kill_all()
	check("a heavy enemy leaves a great grave", army.graves.count() == 1 and army.graves.all[0].is_great)
	army.raise_next(W)
	check("an Undead Knight climbs out", army.count_kind(ArmySim.Kind.KNIGHT) == 1)
	await _reset()

	give(&"grave_walk")
	give(&"raise_warrior")
	await frames(90)
	silence_abilities()
	army.hurt(army.summons[0], 9999.0)
	await frames(2)
	player.souls.add(2)
	await place(army.graves.all[0].position)
	check("running over a grave raises its summon for half", army.count_of(W) == 1 and player.souls.current == 0,
		"%d Souls left" % player.souls.current)
	await _reset()

	give(&"dead_weight")
	var warrior: Summon = army.raise(W, OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
	await frames(50)
	spawn_tough(warrior.position + Vector3(0.0, 0.0, -0.6))
	await frames(12)
	army.hurt(warrior, 9999.0)
	await frames(3)
	check("the enemy it held drags its bones", horde.bodies.has(0, HordeBodies.Flag.DRAGGING))
	await _reset()


func _test_necromancer() -> void:
	section("Necromancer")
	TrainingBuild.set_class(player, &"necromancer", 5)
	player.experience.level = 20
	give(&"raise_warrior", 0, 0, 1)
	await frames(200)
	check("Master of the Dead adds three warriors", army.count_of(W) == 4, "%d" % army.count_of(W))
	check("and halves the cost", army.recruiter.get_cost(W) == 2)

	var warrior: Summon = army.summons[0]
	var from: int = spawn_tough(OPEN_GROUND + Vector3(20.0, 0.0, 0.0))
	horde.status.apply(from, Status.Kind.CORRUPTED, 5.0, 0.4)
	StolenCurses.pass_on(army, warrior, horde.get_agent_position(from))
	var to: int = spawn_tough(OPEN_GROUND + Vector3(-20.0, 0.0, 0.0))
	await frames(1)
	StolenCurses.pass_on(army, warrior, horde.get_agent_position(to))
	check("Stolen Curses passes a status on", horde.status.has(to, Status.Kind.CORRUPTED))
	await _kill_all()

	for n in 10:
		army.raise(W, OPEN_GROUND + Vector3(n - 5.0, 0.0, 2.0))
	await frames(50)
	_spawn_crowd(20, 100000.0)
	var ring: ArmyOrder = army.orders[1]
	ring.set("_wait", 0.0)
	var was_active: bool = false
	var got_up: bool = false
	for n in 60:
		await frames(5)
		if ring.is_active():
			was_active = true
			if not got_up:
				var victim: Summon = army.get_warriors()[0] if not army.get_warriors().is_empty() else null
				if victim != null:
					army.hurt(victim, 99999.0)
					await frames(2)
					got_up = victim.is_alive()
	check("ten warriors encircle the group", was_active)
	check("No Rest gives the fallen back at once", got_up)
	await _kill_all()

	player.skills.press(SkillSlots.Slot.PRIMARY)
	var below: int = 0
	for summon in army.summons:
		if summon.state == Summon.State.SINKING:
			below += 1
	check("From Below sinks the army", below >= 5, "%d sink" % below)

	horde.spawn(1, OPEN_GROUND + Vector3(4.0, 0.0, 0.0))
	await _kill_all()
	await frames(100)
	check("the strongest slain enemy serves", army.count_kind(ArmySim.Kind.CHAMPION) == 1)
	await _reset()


func _test_gravekeeper() -> void:
	section("Gravekeeper")
	TrainingBuild.set_class(player, &"gravekeeper", 3)
	check("the class brings both skills", player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"exhume"
		and player.skills.get_skill(SkillSlots.Slot.MOVEMENT).definition.id == &"grave_step")
	for n in 15:
		horde.spawn(0, OPEN_GROUND + Vector3(n * 0.5 - 3.0, 0.0, -5.0))
	await _kill_all()
	check("every fifteenth death digs a grave", army.graves.count() == 1, "%d" % army.graves.count())
	check("and it stays open longer", army.graves.all[0].time_left > 15.0)

	var spot: Vector3 = army.graves.all[0].position
	horde.spawn(0, spot + Vector3(1.5, 0.0, 0.0))
	horde.status.apply(0, Status.Kind.BURNING, 3.0, 2.0)
	await _kill_all()
	check("a dying enemy taints the grave", army.graves.all[0].taint == Status.Kind.BURNING)
	var walker: int = spawn_tough(spot)
	var heavy_spot: Vector3 = spot
	await frames(8)
	check("the grave gives its status", horde.status.has(walker, Status.Kind.BURNING))
	check("the hands hold who crosses", horde.bodies.has(walker, HordeBodies.Flag.HELD))
	await _kill_all()
	# The grip gives one Soul a second at most.
	await frames(60)
	horde.spawn(1, heavy_spot)
	await frames(8)
	check("Iron Grip holds heavy enemies", horde.get_count() == 1 and horde.bodies.has(0, HordeBodies.Flag.HELD))
	var souls: int = player.souls.current
	await _kill_all()
	check("who dies in the grip gives a Soul", player.souls.current == souls + 1)

	army.graves.clear()
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(60)
	check("Exhume digs three graves and raises three", _count_passing() == 3, "%d" % _count_passing())
	await _reset()

	TrainingBuild.set_class(player, &"gravekeeper", 5)
	for n in 7:
		army.graves.add(OPEN_GROUND + Vector3(n * 2.0 - 6.0, 0.0, 6.0))
	check("endless graves never close", army.graves.all[0].time_left == INF)
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).set("_cooldown_left", 0.0)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(30)
	check("six graves climb out as one body", army.count_of(ArmySim.Unit.COLOSSUS) == 0 and army.count_kind(ArmySim.Kind.COLOSSUS) == 1)

	await place(OPEN_GROUND)
	army.graves.clear()
	var start: Vector3 = player.global_position
	player.skills.press(SkillSlots.Slot.MOVEMENT)
	await frames(50)
	check("Grave Step moves the player and leaves a grave",
		player.global_position.distance_to(start) > 5.0 and army.graves.count() == 1,
		"%.1f m, %d graves" % [player.global_position.distance_to(start), army.graves.count()])
	await _reset()


func _spawn_crowd(amount: int, hit_points: float) -> void:
	for n in amount:
		var angle: float = n * 2.4
		var index: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -6.0) + Vector3(cos(angle), 0.0, sin(angle)) * sqrt(n) * 0.6)
		horde.agents.healths[index] = hit_points
		horde.agents.max_healths[index] = hit_points


func _count_passing() -> int:
	var total: int = 0
	for summon in army.summons:
		if summon.is_passing():
			total += 1
	return total


## An empty arena, a player with nothing, and no army.
func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	for trait_name in player.traits.get_all().duplicate():
		player.traits.remove(trait_name)
	await _kill_all()
	while army.get_count() > 0:
		army.dismiss(army.summons[0])
	army.graves.clear()
	player.souls.current = 0
	for child in arena.get_children():
		if child is BoneEruption or child is CryptGate or child is SinkHole:
			child.queue_free()
	await place(OPEN_GROUND)


## Kills every enemy, those spawned this very tick too.
func _kill_all() -> void:
	await frames(2)
	await clear_horde()
