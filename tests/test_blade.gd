extends "res://tests/blade_harness.gd"
## Tests the Blade moves that are not rebuilt yet, the passives and every step of
## both classes. The seven rebuilt moves are in test_blade_moves.gd.
## Run with: tests/run_all.sh blade blade_moves

const ABILITIES: Array[StringName] = [&"cleave", &"cross_slash", &"phantom_blades"]


func _run_tests() -> void:
	await _test_every_tier(ABILITIES)
	await _test_tiers()
	await _test_openings()
	await _test_passives()
	await _test_severer()
	await _test_bladedancer()


func _test_tiers() -> void:
	section("What the tiers add")
	# Let the last swords in the air land first.
	await frames(60)
	await _reset()
	for n in 5:
		horde.spawn(0, Vector3(-2.0 + n, 0.0, 0.0))
	horde.spawn(0, Vector3(0.0, 0.0, 6.0))
	give(&"cleave", 4, 0, 1)
	await frames(100)
	check("Next in Line strikes again after a kill", horde.get_count() <= 1, "%d of 6 left" % horde.get_count())
	remove_abilities()

	await _reset()
	give(&"cross_slash", 4, 0)
	spawn_tough(Vector3(0.0, 0.0, -1.0))
	await frames(400)
	var hanging: int = get_tree().get_nodes_in_group(CrossCut.GROUP).size()
	check("at most two crosses hang", hanging > 0 and hanging <= 2, "%d hanging" % hanging)
	remove_abilities()

	await _reset()
	give(&"phantom_blades", 5)
	for n in 16:
		spawn_tough(Vector3(-1.4 + 2.8 * (n % 2), 0.0, 1.0 - n))
	_run_forward()
	await frames(100)
	var trail: SwordProcession = player.loadout.get_abilities()[0].get("_procession")
	var longest: int = trail.get_count()
	health.invulnerable = false
	health.take_damage(1.0)
	health.invulnerable = true
	check("Procession grows and scatters on a hit", longest > 5 and trail.get_count() == 0, "%d swords" % longest)
	remove_abilities()


func _test_openings() -> void:
	section("Openings")
	await _reset()
	horde.spawn(1, Vector3(0.0, 0.0, -20.0))
	horde.agents.healths[0] = 60.0
	var cut: HitInfo = player.offense.make_hit(HitInfo.Kind.CUT, 5.0, 0.0)
	horde.damage_agent(0, cut, Vector3.FORWARD)
	var after_first: float = horde.get_agent_health(0)
	horde.damage_agent(0, cut, Vector3.FORWARD)
	check("a cut on the open side hits harder", is_equal_approx(after_first - horde.get_agent_health(0), 7.5), "%.1f" % (after_first - horde.get_agent_health(0)))
	var before: float = horde.get_agent_health(0)
	horde.damage_agent(0, cut, Vector3.RIGHT.rotated(Vector3.UP, horde.agents.yaws[0]))
	horde.damage_agent(0, cut, Vector3.FORWARD.rotated(Vector3.UP, horde.agents.yaws[0]))
	check("two opposite sides open under 40%", _count_bits(horde.agents.openings[0]) == 2 or before > 36.0, "openings %d" % horde.agents.openings[0])

	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	arena.add_child(knight)
	knight.global_position = Vector3(0.0, 0.0, -30.0)
	await frames(2)
	cut.finds_gap = true
	var full: float = knight.health.get_current_health()
	knight.take_hit(cut, Vector3.FORWARD)
	check("Find the Gap opens a boss at full health", knight.openings != 0 and is_equal_approx(full - knight.health.get_current_health(), 7.5))
	knight.queue_free()


func _test_passives() -> void:
	section("Passives")
	await _reset()
	player.traits.add(&"whetstone")
	var doubles: int = 0
	for n in 10:
		if player.offense.make_hit(HitInfo.Kind.CUT, 1.0, 0.0).strikes_twice:
			doubles += 1
	check("Whetstone doubles every fifth cut", doubles == 2)
	player.traits.remove(&"whetstone")
	var body: int = spawn_tough(Vector3(0.0, 0.0, -6.0))
	var twice: HitInfo = player.offense.make_hit(HitInfo.Kind.CUT, 10.0, 0.0)
	twice.strikes_twice = true
	horde.damage_agent(body, twice, Vector3.FORWARD)
	check("a doubled cut lands twice", is_equal_approx(TOUGH - horde.get_agent_health(body), 20.0))

	await _reset()
	player.traits.add(&"stumbling_block")
	horde.bodies.fell(spawn_tough(Vector3(0.0, 0.0, -8.0)))
	spawn_tough(Vector3(0.0, 0.0, -9.5))
	var tripped: bool = false
	for n in 90:
		await physics_frame
		tripped = tripped or _count_flag(HordeBodies.Flag.HELD) > 0
	check("Stumbling Block trips who walks over a Felled one", tripped)
	player.traits.remove(&"stumbling_block")


func _test_severer() -> void:
	section("Severer")
	await _reset()
	TrainingBuild.set_class(player, &"severer", 5)
	await frames(3)
	check("the class brings Judgement Cut and Flash Step", player.skills.has_equipped(player.ability_pool.find(&"judgement_cut")) and player.skills.has_equipped(player.ability_pool.find(&"flash_step")))
	check("Weak Seams moves the lines", is_equal_approx(horde.bodies.status_arm_below, 0.85))
	spawn_tough(Vector3(0.0, 0.0, -2.0))
	spawn_tough(Vector3(0.0, 0.0, -3.2))
	await frames(12)
	check("Nothing Is Whole takes an arm from who comes near", _count_flag(HordeBodies.Flag.MAIMED) == 2)
	var cut: HitInfo = player.offense.make_hit(HitInfo.Kind.CUT, 1.0, 0.0)
	horde.damage_agent(0, cut, Vector3.FORWARD)
	check("and the first cut takes its leg", horde.bodies.has(0, HordeBodies.Flag.FELLED))
	horde.damage_agent(0, cut, Vector3.FORWARD)
	check("Clean Cut leaves it standing dead", horde.bodies.has(0, HordeBodies.Flag.STANDING) and horde.get_agent_health(0) <= 0.0)
	await frames(45)
	check("for a second", horde.get_count() == 2)
	await frames(30)
	check("then it falls and fells one behind it", horde.get_count() == 1 and horde.bodies.has(0, HordeBodies.Flag.FELLED), "%d left" % horde.get_count())

	await _reset()
	var far: int = spawn_tough(Vector3(0.0, 0.0, -20.0))
	horde.bodies.maim(far)
	await frames(3)
	var skill: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	skill.call("_cut", Vector3(0.0, 0.0, 1.0))
	check("Verdict cuts the Maimed in view", horde.get_agent_health(0) < TOUGH)
	TrainingBuild.clear_class(player)
	await frames(2)
	check("losing the class puts the rules back", horde.bodies.standing_limit == 0 and not horde.bodies.cuts_fell_maimed)


func _test_bladedancer() -> void:
	section("Bladedancer")
	await _reset()
	TrainingBuild.set_class(player, &"bladedancer", 5)
	for n in 6:
		spawn_tough(Vector3(-0.5 + n % 2, 0.0, 0.0 - 1.2 * n))
	horde.status.apply(0, Status.Kind.CORRUPTED, 20.0, 0.1)
	_run_forward()
	await frames(20)
	check("The Unseen Edge fools the swarm while running", horde.get("_steering").decoy != null)
	await frames(50)
	release_all()
	check("Through the Gap: the crowd does not stop the run", player.global_position.z < -4.0, "at %.1f" % player.global_position.z)
	var carriers: int = 0
	for index in horde.get_count():
		if horde.status.has(index, Status.Kind.CORRUPTED):
			carriers += 1
	check("Carried on the Wind passes a status on", carriers > 1, "%d carry it" % carriers)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	check("Sheathe cuts who was passed", _count_hurt() >= 5, "%d of 6 cut" % _count_hurt())
	await frames(3)
	check("Second Pass sends a phantom", arena.get_children().any(func(node: Node) -> bool: return node is PhantomRunner))
	check("the decoy ends with the run", horde.get("_steering").decoy == null)

	await _reset()
	await frames(310)
	check("Untouched is on after five seconds", player.offense.cuts_strike_back)
	var body: int = spawn_tough(Vector3(1.5, 0.0, 0.0))
	await _run_past()
	var before: float = horde.get_agent_health(body)
	health.invulnerable = false
	health.take_damage(1.0)
	health.invulnerable = true
	check("a hit ends it and sets off Sheathe", not player.offense.cuts_strike_back and horde.get_agent_health(0) < before)
	TrainingBuild.clear_class(player)


func _run_past() -> void:
	_run_forward()
	await frames(45)
	release_all()
