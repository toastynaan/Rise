extends "res://tests/test_harness.gd"
## Tests the class skills of Fire, Frost, Lightning, Void and Soul, and the
## passives that change a status. The rules of a school are in its own test.
## Run with: tests/run_all.sh class_skills

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)
const FAR_AWAY: Vector3 = Vector3(9.0, 0.0, 3.0)
const SKILLS: Array[StringName] = [&"meteor", &"absolute_zero", &"thunder_spear", &"black_hole", &"reap"]
## The four spots beside FAR_AWAY that neighbours are put on.
const BESIDE: Array[Vector3] = [Vector3(1.3, 0.0, 0.0), Vector3(-1.3, 0.0, 0.0), Vector3(0.0, 0.0, 1.3), Vector3(0.0, 0.0, -1.3)]


func _run_tests() -> void:
	await _test_skills()
	await _test_passives()


## Each class skill is fired once at a ring of enemies and must deal
## damage with no script error.
func _test_skills() -> void:
	section("Class skills")
	var pool: AbilityPool = player.ability_pool
	for id in SKILLS:
		await _reset()
		remove_abilities()
		player.skills.equip(SkillSlots.Slot.PRIMARY, pool.find(id))
		await frames(2)
		spawn_ring(12, _get_skill_target(id), 2.0)
		# The swarm finds its enemies by a grid that is rebuilt each tick.
		await frames(2)
		var before: float = player.damage_log.get_amount(id)
		player.skills.press(SkillSlots.Slot.PRIMARY)
		player.skills.release(SkillSlots.Slot.PRIMARY)
		await frames(200)
		var dealt: float = player.damage_log.get_amount(id) - before
		check("%s deals damage" % pool.find(id).display_name, dealt > 0.0, "%.0f" % dealt)
		check("%s goes on cooldown" % pool.find(id).display_name, not player.skills.get_skill(SkillSlots.Slot.PRIMARY).is_ready())

	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, pool.find(&"absolute_zero"))
	await frames(2)
	spawn_ring(8, player.global_position, 4.0)
	for index in horde.get_count():
		horde.agents.healths[index] = TOUGH
	await frames(2)
	player.skills.press(SkillSlots.Slot.PRIMARY)
	await frames(12)
	check("Absolute Zero freezes the enemies around the player", _count_with(Status.Kind.FROZEN) == 8, "%d of 8 frozen" % _count_with(Status.Kind.FROZEN))


func _test_passives() -> void:
	section("Passives that change a status")
	give(&"shatter")
	await frames(3)
	await _spawn_body_with_neighbours(1)
	horde.status.apply(0, Status.Kind.FROZEN, 5.0, 0.0)
	_kill(0)
	await frames(3)
	check("Shatter: a Frozen enemy that dies hurts its neighbour", _count_hurt(14.0) == 1, "%d of 1 lost 14" % _count_hurt(14.0))

	give(&"conductor")
	await frames(3)
	await _reset()
	for n in 3:
		spawn_tough(FAR_AWAY + Vector3(1.5 * n, 0.0, 0.0))
	horde.status.apply(1, Status.Kind.SHOCKED, 5.0, 30.0)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 1.0
	horde.damage_agent(1, hit, Vector3.ZERO)
	await frames(3)
	check("Conductor: a shock arc strikes two enemies", is_equal_approx(_get_lost(0), 30.0) and is_equal_approx(_get_lost(2), 30.0), "lost %.0f and %.0f" % [_get_lost(0), _get_lost(2)])

	give(&"wildfire")
	await frames(3)
	await _spawn_body_with_neighbours(4)
	horde.status.apply(0, Status.Kind.BURNING, 5.0, 10.0)
	_kill(0)
	await frames(3)
	check("Wildfire: the fire jumps to four enemies", _count_with(Status.Kind.BURNING) == 4, "%d of 4 burning" % _count_with(Status.Kind.BURNING))

	give(&"unravel")
	await frames(3)
	await _reset()
	var corrupted: int = spawn_tough(FAR_AWAY)
	horde.status.apply(corrupted, Status.Kind.CORRUPTED, 5.0, 0.2)
	hit.damage = 100.0
	horde.damage_agent(corrupted, hit, Vector3.ZERO)
	check("Unravel: a Corrupted enemy takes 15% more on top", is_equal_approx(_get_lost(corrupted), 135.0), "lost %.0f" % _get_lost(corrupted))

	# One tick, so the swarm's grid knows the enemy and the reset finds it.
	await frames(2)
	await _reset()
	remove_abilities()
	give(&"soul_drain")
	give(&"soul_feast")
	silence_abilities()
	horde.spawn(0, FAR_AWAY)
	horde.status.apply(0, Status.Kind.MARKED, 5.0, 0.5)
	var souls_before: int = player.souls.current
	_kill(0)
	await frames(2)
	check("Soul Feast: a Marked enemy gives two Souls", player.souls.current == souls_before + 2, "%d -> %d" % [souls_before, player.souls.current])


## Where the ring of enemies goes for each skill: where the skill lands.
func _get_skill_target(id: StringName) -> Vector3:
	var origin: Vector3 = player.global_position
	match id:
		&"meteor":
			return SkillAim.get_ground_point(player, 22.0)
		&"black_hole":
			return SkillAim.get_ground_point(player, 20.0)
		&"thunder_spear":
			return origin + SkillAim.get_flat_direction(player) * 6.0
	return origin


## Clears the swarm, then adds a normal Crawler (index 0) far from the
## player with `count` tough ones beside it. Returns the neighbours.
func _spawn_body_with_neighbours(count: int) -> Array[int]:
	await _reset()
	horde.spawn(0, FAR_AWAY)
	var neighbours: Array[int] = []
	for n in count:
		neighbours.append(spawn_tough(FAR_AWAY + BESIDE[n]))
	return neighbours


func _kill(index: int) -> void:
	var hit: HitInfo = HitInfo.new()
	hit.damage = 1000.0
	horde.damage_agent(index, hit, Vector3.ZERO)


## The health a tough enemy has lost.
func _get_lost(index: int) -> float:
	return TOUGH - horde.get_agent_health(index)


## How many living enemies have lost exactly `amount` health. An enemy's
## number changes when another one dies, so tests that kill one count.
func _count_hurt(amount: float) -> int:
	var count: int = 0
	for index in horde.get_count():
		if is_equal_approx(_get_lost(index), amount):
			count += 1
	return count


## How many living enemies have the status.
func _count_with(kind: int) -> int:
	var count: int = 0
	for index in horde.get_count():
		if horde.get_agent_health(index) > 0.0 and horde.status.has(index, kind):
			count += 1
	return count


func _reset() -> void:
	await clear_horde()
	await place(OPEN_GROUND)
