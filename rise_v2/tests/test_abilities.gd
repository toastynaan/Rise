extends "res://tests/test_harness.gd"
## Tests the automatic abilities, the hand-fired skills and the rules that
## let them combine. Run with: tests/run_all.sh abilities

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)


func _run_tests() -> void:
	await _test_blade()
	await _test_force()
	await _test_skills()
	await _test_combinations()


func _test_blade() -> void:
	section("Blade abilities")
	await _reset()
	_spawn_row(8, Vector3(0.0, 0.0, -4.0), Vector3(0.0, 0.0, -1.0))
	give(&"severing_slash")
	await frames(75)
	var killed: int = 8 - horde.get_count()
	check("a new Severing Slash cuts one enemy per wave", killed == 1, "%d killed by the first wave" % killed)
	raise(&"severing_slash", "pierce", 2)
	await frames(78)
	check("two more enemies cut after two upgrades", 8 - horde.get_count() == 4, "%d killed by two waves" % (8 - horde.get_count()))
	raise(&"severing_slash", "pierce", 4)
	var slash: Ability = player.loadout.get_abilities()[0]
	check("the last step cuts everything and breakable walls", slash.value("pierce") > 100.0 and slash.value("cuts_walls") == 1.0)
	await clear_horde()
	_silence_abilities()

	give(&"blade_orbit")
	upgrade(&"blade_orbit", 8)
	_spawn_ring(10, player.global_position, 2.6)
	await frames(240)
	check("Blade Orbit cuts enemies pressed against the player", horde.get_count() <= 1, "%d of 10 left" % horde.get_count())
	await clear_horde()

	_spawn_row(4, Vector3(3.0, 0.0, 1.0), Vector3(0.6, 0.0, 0.0))
	horde.spawn(1, Vector3(-4.0, 0.0, 3.0))
	var brute: int = horde.get_count() - 1
	var before: float = horde.get_agent_health(brute)
	_silence_abilities()
	give(&"cleave")
	await frames(60)
	check("Cleave picks the toughest enemy", horde.get_agent_health(_find_brute()) < before,
		"brute health %.0f -> %.0f" % [before, horde.get_agent_health(_find_brute())])


func _test_force() -> void:
	section("Force abilities")
	await _reset()
	give(&"psychic_bolt")
	raise(&"psychic_bolt", "force", 2)
	# Two tough Crawlers about the same distance away. Only the slightly
	# nearer one, the bolt's target, is pushed back.
	horde.spawn(0, Vector3(0.0, 0.0, -5.0))
	horde.spawn(0, Vector3(8.4, 0.0, 3.0))
	horde.agents.healths[0] = 1000.0
	horde.agents.healths[1] = 1000.0
	await frames(60)
	var target_distance: float = horde.get_agent_position(0).distance_to(player.global_position)
	var other_distance: float = horde.get_agent_position(1).distance_to(player.global_position)
	check("Psychic Bolt knocks its target back", horde.get_agent_health(0) < 1000.0 and target_distance > other_distance + 1.0,
		"target %.1f m away, untouched enemy %.1f m" % [target_distance, other_distance])
	await clear_horde()
	_silence_abilities()

	give(&"gravity_well")
	raise(&"gravity_well", "radius", 3)
	raise(&"gravity_well", "duration", 1)
	_spawn_ring(12, Vector3(0.0, 0.0, -9.0), 4.0)
	_spawn_ring(12, Vector3(0.0, 0.0, -9.0), 2.0)
	var spread_before: float = _get_spread()
	await frames(150)
	var spread_after: float = _get_spread()
	check("Gravity Well drags a group together", spread_after < spread_before * 0.45,
		"spread %.1f m -> %.1f m" % [spread_before, spread_after])
	await clear_horde()
	_silence_abilities()
	await frames(200)

	_spawn_ring(12, Vector3(0.0, 0.0, -10.0), 1.5)
	horde.spawn(0, Vector3(1.5, 0.0, 3.0))
	give(&"telekinetic_grasp")
	raise(&"telekinetic_grasp", "radius", 2)
	await frames(110)
	check("Telekinetic Grasp hurls an enemy into the group", horde.get_count() <= 8,
		"%d of 13 left" % horde.get_count())


func _test_skills() -> void:
	section("Hand-fired skills")
	await _reset()
	_silence_abilities()
	var pool: AbilityPool = player.ability_pool
	player.skills.equip(SkillSlots.Slot.PRIMARY, pool.find(&"kinetic_slam"))
	player.skills.equip(SkillSlots.Slot.SECONDARY, pool.find(&"judgement_cut"))
	player.skills.equip(SkillSlots.Slot.MOVEMENT, pool.find(&"flash_step"))
	await frames(2)

	_spawn_ring(16, player.global_position, 3.5)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(90)
	check("Kinetic Slam clears the ground around the landing", horde.get_count() <= 2, "%d of 16 left" % horde.get_count())
	check("Kinetic Slam goes on cooldown", not player.skills.get_skill(SkillSlots.Slot.PRIMARY).is_ready())
	await clear_horde()

	var cut: ManualSkill = player.skills.get_skill(SkillSlots.Slot.SECONDARY)
	_spawn_ring(12, cut.call("_get_aim_point"), 2.5)
	player.skills.press(SkillSlots.Slot.SECONDARY)
	await frames(10)
	player.skills.release(SkillSlots.Slot.SECONDARY)
	await frames(30)
	check("Judgement Cut slices everything in the marked zone", horde.get_count() <= 1, "%d of 12 left" % horde.get_count())
	await clear_horde()

	health.invulnerable = false
	var start: Vector3 = player.global_position
	player.skills.press(SkillSlots.Slot.MOVEMENT)
	await frames(3)
	health.take_damage(50.0)
	await frames(20)
	check("Flash Step dashes several meters", player.global_position.distance_to(start) > 4.0,
		"moved %.1f m" % player.global_position.distance_to(start))
	check("Flash Step cannot be hit", health.get_ratio() == 1.0)
	health.invulnerable = true


func _test_combinations() -> void:
	section("Rules that combine")
	await _reset()
	# A staggered enemy takes extra cut damage.
	horde.spawn(1, Vector3(0.0, 0.0, -4.0))
	horde.spawn(1, Vector3(8.0, 0.0, -4.0))
	await frames(2)
	var push: HitInfo = HitInfo.new()
	push.force = 12.0
	horde.damage_agent(0, push, Vector3.FORWARD)
	var cut: HitInfo = HitInfo.new()
	cut.kind = HitInfo.Kind.CUT
	cut.damage = 20.0
	horde.damage_agent(0, cut, Vector3.FORWARD)
	horde.damage_agent(1, cut, Vector3.FORWARD)
	check("a knocked-back enemy takes more cut damage", horde.get_agent_health(0) < horde.get_agent_health(1),
		"%.0f against %.0f" % [horde.get_agent_health(0), horde.get_agent_health(1)])
	await clear_horde()

	# A launched body hurts what it lands on, once.
	player.traits.add(&"body_impacts")
	horde.spawn(0, Vector3(0.0, 0.0, -4.0))
	_spawn_ring(8, Vector3(0.0, 0.0, -12.0), 1.0)
	await frames(2)
	var launch: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, 50.0, 12.0)
	launch.lift = 0.5
	horde.damage_agent(0, launch, Vector3.FORWARD)
	await frames(90)
	check("a launched body kills where it lands", horde.get_count() < 8, "%d of 8 left" % horde.get_count())
	await clear_horde()

	# The Severer's execute.
	player.traits.add(&"execute")
	horde.spawn(1, Vector3(0.0, 0.0, -4.0))
	await frames(2)
	var chip: HitInfo = HitInfo.new()
	chip.damage = 70.0
	horde.damage_agent(0, chip, Vector3.FORWARD)
	horde.damage_agent(0, player.offense.make_hit(HitInfo.Kind.CUT, 1.0, 0.0), Vector3.FORWARD)
	await frames(3)
	check("a cut executes an enemy under a quarter health", horde.get_count() == 0)

	# A kill that sprays the enemies behind it starts a second search for
	# targets. The first attack must still reach every one of its own.
	player.traits.add(&"bleeding_edge")
	_spawn_ring(12, Vector3(0.0, 0.0, -10.0), 2.0)
	await frames(2)
	Hits.circle(self, Vector3(0.0, 0.0, -10.0), 4.0, player.offense.make_hit(HitInfo.Kind.CUT, 1000.0, 3.0))
	await frames(3)
	check("an area cut with Bleeding Edge kills all it covers", horde.get_count() == 0, "%d of 12 left" % horde.get_count())


func _reset() -> void:
	await clear_horde()
	await place(OPEN_GROUND)


## Switches off every ability the player owns, so the next one is tested
## alone.
func _silence_abilities() -> void:
	for ability in player.loadout.get_abilities():
		ability.set_physics_process(false)


func _spawn_row(count: int, start: Vector3, step: Vector3) -> void:
	for n in count:
		horde.spawn(0, start + step * n)


func _spawn_ring(count: int, center: Vector3, radius: float) -> void:
	for n in count:
		var angle: float = TAU * n / count
		horde.spawn(0, center + Vector3(cos(angle), 0.0, sin(angle)) * radius)


func _find_brute() -> int:
	for index in horde.get_count():
		if horde.is_agent_heavy(index):
			return index
	return 0


## The average distance of the swarm from its own middle.
func _get_spread() -> float:
	var middle: Vector3 = Vector3.ZERO
	for index in horde.get_count():
		middle += horde.get_agent_position(index)
	middle /= maxf(horde.get_count(), 1.0)
	var total: float = 0.0
	for index in horde.get_count():
		total += middle.distance_to(horde.get_agent_position(index))
	return total / maxf(horde.get_count(), 1.0)
