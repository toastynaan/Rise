extends "res://tests/test_harness.gd"
## Tests the automatic abilities, the hand-fired skills and the rules that
## let them combine. Run with: tests/run_all.sh abilities
## or four times as fast, in parts that run side by side:
##   JOBS=8 tests/run_all.sh abilities:rules abilities:mixed abilities:extra_fire
##       abilities:extra_frost abilities:extra_blood abilities:extra_blade
##       abilities:extra_gravity

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const RUNNING_MOVES: Array[StringName] = [&"flame_trail", &"phantom_blades", &"debris_storm", &"blizzard"]
const PRESSING_MOVES: Array[StringName] = [&"fire_ring", &"water_pulse", &"gravity_pulse", &"blood_pool", &"fire_mine"]
const FIRST_SCHOOLS: Array[int] = [Schools.School.FIRE, Schools.School.FROST, Schools.School.BLOOD, Schools.School.BLADE, Schools.School.FORCE]


func _run_tests() -> void:
	if wants("rules"):
		await _test_blade()
		await _test_gravity()
		await _test_skills()
		await _test_combinations()
		await _test_grades()
	for school in FIRST_SCHOOLS:
		if wants("extra_%s" % Schools.name_of(school).to_lower()):
			await _test_extra_projectiles(school)
	if wants("mixed"):
		await _test_mixed_forms()


func _test_blade() -> void:
	section("Blade abilities")
	await _reset()
	_spawn_row(8, Vector3(0.0, 0.0, -4.0), Vector3(0.0, 0.0, -1.0))
	give(&"severing_slash")
	await frames(75)
	var killed: int = 8 - horde.get_count()
	check("a new Severing Slash cuts one enemy", killed == 1, "%d killed by the first" % killed)
	raise(&"severing_slash", "pierce", 2)
	await frames(78)
	check("two more enemies cut after two upgrades", 8 - horde.get_count() == 4, "%d killed by two" % (8 - horde.get_count()))
	var slash: Ability = player.loadout.get_abilities()[0]
	slash.set_tier(AbilityTier.Tier.LEGENDARY)
	check("at Legendary it cuts everything and breakable walls", slash.value("pierce") > 100.0 and slash.value("cuts_walls") == 1.0)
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


func _test_gravity() -> void:
	section("Gravity abilities")
	await _reset()
	give(&"force_push")
	raise(&"force_push", "force", 2)
	# Two tough Crawlers about the same distance away. Only the slightly
	# nearer one, the bolt's target, is pushed back.
	horde.spawn(0, Vector3(0.0, 0.0, -5.0))
	horde.spawn(0, Vector3(8.4, 0.0, 3.0))
	horde.agents.healths[0] = 1000.0
	horde.agents.healths[1] = 1000.0
	await frames(60)
	var target_distance: float = horde.get_agent_position(0).distance_to(player.global_position)
	var other_distance: float = horde.get_agent_position(1).distance_to(player.global_position)
	check("Force Push knocks its target back", horde.get_agent_health(0) < 1000.0 and target_distance > other_distance + 1.0,
		"target %.1f m away, untouched enemy %.1f m" % [target_distance, other_distance])
	await clear_horde()
	_silence_abilities()

	give(&"force_crush")
	raise(&"force_crush", "radius", 3)
	raise(&"force_crush", "duration", 1)
	_spawn_ring(12, Vector3(0.0, 0.0, -9.0), 4.0)
	_spawn_ring(12, Vector3(0.0, 0.0, -9.0), 2.0)
	var spread_before: float = _get_spread()
	await frames(150)
	var spread_after: float = _get_spread()
	check("Force Crush drags a group together", spread_after < spread_before * 0.45,
		"spread %.1f m -> %.1f m" % [spread_before, spread_after])
	await clear_horde()
	_silence_abilities()
	await frames(200)

	_spawn_ring(12, Vector3(0.0, 0.0, -10.0), 1.5)
	horde.spawn(0, Vector3(1.5, 0.0, 3.0))
	give(&"gravity_throw")
	raise(&"gravity_throw", "radius", 2)
	await frames(110)
	check("Gravity Throw hurls an enemy into the group", horde.get_count() <= 8,
		"%d of 13 left" % horde.get_count())


func _test_skills() -> void:
	section("Hand-fired skills")
	await _reset()
	_silence_abilities()
	var pool: AbilityPool = player.ability_pool
	player.skills.equip(SkillSlots.Slot.PRIMARY, pool.find(&"kinetic_slam"))
	player.skills.equip(SkillSlots.Slot.MOVEMENT, pool.find(&"flash_step"))
	await frames(2)

	_spawn_ring(16, player.global_position, 3.5)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(90)
	check("Kinetic Slam clears the ground around the landing", horde.get_count() <= 2, "%d of 16 left" % horde.get_count())
	check("Kinetic Slam goes on cooldown", not player.skills.get_skill(SkillSlots.Slot.PRIMARY).is_ready())
	await clear_horde()

	player.skills.equip(SkillSlots.Slot.PRIMARY, pool.find(&"judgement_cut"))
	await frames(2)
	var cut: ManualSkill = player.skills.get_skill(SkillSlots.Slot.PRIMARY)
	_spawn_ring(12, cut.call("_get_aim_point"), 2.5)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(10)
	player.skills.release(SkillSlots.Slot.PRIMARY)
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

	# A launched body hurts what it lands on, once. Some bodies fly faster, both
	# forward and up, and so come down further away.
	var flight: float = BodyKind.of(horde.enemy_types[0]).flight
	player.traits.add(&"living_shot")
	horde.spawn(0, Vector3(0.0, 0.0, -4.0))
	_spawn_ring(8, Vector3(0.0, 0.0, -4.0 - 8.0 * flight * flight), 1.0)
	await frames(2)
	var launch: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, 50.0, 12.0)
	launch.lift = 0.5
	horde.damage_agent(0, launch, Vector3.FORWARD)
	await frames(90)
	check("a launched body kills where it lands", horde.get_count() < 8, "%d of 8 left" % horde.get_count())
	await clear_horde()

	# The Severer's Clean Cut.
	player.traits.add(&"clean_cut")
	var crawler: int = spawn_tough(Vector3(0.0, 0.0, -4.0))
	horde.bodies.fell(crawler)
	horde.damage_agent(crawler, player.offense.make_hit(HitInfo.Kind.CUT, 1.0, 0.0), Vector3.FORWARD)
	await frames(3)
	check("Clean Cut kills a crawling enemy at a touch", horde.get_count() == 0)

	# A kill that sprays the enemies behind it starts a second search for
	# targets. The first attack must still reach every one of its own.
	player.traits.add(&"bleeding_edge")
	_spawn_ring(12, Vector3(0.0, 0.0, -10.0), 2.0)
	await frames(2)
	Hits.circle(self, Vector3(0.0, 0.0, -10.0), 4.0, player.offense.make_hit(HitInfo.Kind.CUT, 1000.0, 3.0))
	await frames(3)
	check("an area cut with Bleeding Edge kills all it covers", horde.get_count() == 0, "%d of 12 left" % horde.get_count())


func _test_grades() -> void:
	section("Grades")
	await _reset()
	remove_abilities()
	give(&"fireball", AbilityTier.Tier.UNCOMMON)
	var fireball: Ability = player.loadout.get_abilities()[0]
	player.stats.set_bonus(&"test", PlayerStats.Bonus.HIT_DAMAGE, 1.0)
	player.stats.set_bonus(&"test", PlayerStats.Bonus.OVER_TIME, 1.0)
	var hit: HitInfo = fireball.make_hit(HitInfo.Kind.BLUNT, 10.0, 0.0)
	check("grade B uses all of a bonus", is_equal_approx(hit.damage, 20.0), "%.1f damage" % hit.damage)
	fireball.set_tier(AbilityTier.Tier.RARE)
	fireball.choose_milestone(fireball.definition.find_milestone(&"scorch"))
	hit = fireball.make_hit(HitInfo.Kind.BLUNT, 10.0, 0.0)
	var lasting: HitInfo = fireball.make_lasting_hit(HitInfo.Kind.BLUNT, 10.0, 0.0)
	check("Scorch hits at C and burns the floor at A", is_equal_approx(hit.damage, 15.0) and is_equal_approx(lasting.damage, 25.0),
		"%.1f and %.1f damage" % [hit.damage, lasting.damage])
	check("a grade can be raised once from C to B and once to A", fireball.raise_grade(AbilityGrades.Kind.HIT) and fireball.raise_grade(AbilityGrades.Kind.HIT) and not fireball.raise_grade(AbilityGrades.Kind.HIT))
	player.stats.set_bonus(&"test", PlayerStats.Bonus.HIT_DAMAGE, 0.0)
	player.stats.set_bonus(&"test", PlayerStats.Bonus.OVER_TIME, 0.0)
	player.stats.set_bonus(&"test", PlayerStats.Bonus.ATTACK_SPEED, 30.0)
	var most: float = Ability.MOST_PER_SECOND * fireball.value("cooldown")
	check("attack speed past six casts a second becomes damage", fireball.get_overflow() > 1.5 and is_equal_approx(fireball.get_rate() / most, fireball.get_overflow()))
	player.stats.set_bonus(&"test", PlayerStats.Bonus.ATTACK_SPEED, 0.0)
	remove_abilities()


## Every move of a school has to do more with extra projectiles.
func _test_extra_projectiles(school: int) -> void:
	section("Extra projectiles of %s" % Schools.name_of(school))
	for definition in player.ability_pool.abilities:
		if definition.kind != AbilityDefinition.Kind.AUTO or definition.is_merged or definition.fusion != &"" or definition.school != school:
			continue
		var plain: float = await _measure_volley(definition.id, 0)
		var more: float = await _measure_volley(definition.id, 8)
		check("%s does more with eight extra projectiles" % definition.display_name, more > plain * 1.1, "%.0f against %.0f damage" % [more, plain])


## The damage a move deals in six seconds to tough enemies all around. They only
## press in for moves that push them away, and the player only runs for moves
## that need it.
func _measure_volley(id: StringName, extra: int) -> float:
	await _reset()
	remove_abilities()
	# What the move before this one left behind has to end first.
	await frames(150)
	seed(7)
	player.stats.set_bonus(&"test", PlayerStats.Bonus.PROJECTILES, extra)
	for n in 60:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, n * 2.4)
		var enemy: int = spawn_tough(player.global_position + way * (1.6 + 0.12 * n))
		if id not in PRESSING_MOVES:
			horde.bodies.hold(enemy, 60.0)
		if n % 2 == 0:
			horde.wounds.open(enemy, 3, 5.0)
	give(id, AbilityTier.Tier.COMMON, 0, 8)
	var before: float = _get_total_health()
	for n in 12:
		if id in RUNNING_MOVES:
			Input.action_press(["move_forward", "move_back"][n % 2])
		await frames(30)
		release_all()
	player.stats.set_bonus(&"test", PlayerStats.Bonus.PROJECTILES, 0)
	return before - _get_total_health()


## A mixed form has to work without its Fusion.
func _test_mixed_forms() -> void:
	section("Mixed forms without a class")
	for definition in player.ability_pool.abilities:
		for form in definition.milestones:
			if form.mixes:
				await _check_mixed_form(definition.id, form)
	remove_abilities()


func _check_mixed_form(id: StringName, form: AbilityMilestone) -> void:
	await _reset()
	remove_abilities()
	for n in 40:
		var enemy: int = spawn_tough(player.global_position + Vector3.FORWARD.rotated(Vector3.UP, n * 2.4) * (1.6 + 0.12 * n))
		if n % 2 == 0:
			horde.wounds.open(enemy, 3, 5.0)
	TrainingBuild.set_ability(player, id, AbilityTier.Tier.EPIC, 0, 0, false, form.id)
	var before: float = player.damage_log.get_amount(id)
	for n in 8:
		# Some of them only strike enemies on the floor, or while the player runs.
		horde.bodies.put_down(n, 1.0)
		if id in RUNNING_MOVES:
			Input.action_press(["move_forward", "move_back"][n % 2])
		await frames(25)
		release_all()
	var dealt: float = player.damage_log.get_amount(id) - before
	check("%s (%s)" % [form.title, id], dealt > 0.0 and not player.fusions.has(form.fusion), "%.0f damage" % dealt)


func _get_total_health() -> float:
	var total: float = 0.0
	for index in horde.get_count():
		total += horde.get_agent_health(index)
	return total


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
