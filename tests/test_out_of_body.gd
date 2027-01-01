extends "res://tests/test_harness.gd"
## Tests the Out of Body Fusion (Soul + Force): souls that fly and the bodies
## they leave, the three transformations, Soul Flail, Exorcism and the class
## line.
## Run with: tests/run_all.sh out_of_body

const GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)

var marks: MarkRules:
	get:
		return horde.status.marks
var rule: OutOfBodyRule:
	get:
		return horde.bodies.force.souls


func _run_tests() -> void:
	await _test_rule()
	await _test_limits()
	await _test_tough()
	await _test_straight_through()
	await _test_ghost_stones()
	await _test_loose_anchor()
	await _test_soul_flail()
	await _test_exorcism()
	await _test_class_line()


func _test_rule() -> void:
	section("The soul flies and the body stays")
	await _reset()
	for n in 3:
		await clear_horde()
		await frames(2)
		var foe: Foe = Foe.from_swarm(horde, _spawn_marked(GROUND + Vector3(0.0, 0.0, -2.0)))
		var behind: int = _spawn_still(GROUND + Vector3(0.1, 0.0, -6.0))
		var aside: int = _spawn_still(GROUND + Vector3(3.0, 0.0, -6.0))
		_push(foe.get_index())
		await frames(8)
		var index: int = foe.get_index()
		check("knock %d: the body stays on its feet" % (n + 1), foe.get_position().distance_to(GROUND + Vector3(0.0, 0.0, -2.0)) < 0.3 and not horde.bodies.has(index, HordeBodies.Flag.FLYING))
		check("it cannot walk or attack, and is open to the player", horde.agents.attack_scales[index] == 0.0 and horde.status.shock.is_open(index))
		await frames(50)
		check("the soul Marks and hurts who it passes", marks.is_marked(behind) and horde.agents.healths[behind] < TOUGH)
		check("and nobody else", not marks.is_marked(aside))
		check("8 m back", absf(rule.souls[0].place.z - (GROUND.z - 10.0)) < 0.8, "%.1f" % rule.souls[0].place.z)
		var before: float = horde.agents.healths[index]
		await frames(75)
		check("home after two seconds, and it hurts", rule.souls.is_empty() and horde.agents.healths[index] < before)
		check("the body is itself again", horde.agents.radii[index] > 0.0 and not horde.status.shock.is_numb(index) and horde.agents.attack_scales[index] == 1.0)
	var plain: int = _spawn_still(GROUND + Vector3(4.0, 0.0, -2.0))
	_push(plain)
	await frames(2)
	check("an unmarked one is thrown", horde.bodies.has(plain, HordeBodies.Flag.FLYING))
	var walker: int = _spawn_marked(GROUND + Vector3(0.0, 0.0, 2.0))
	_push(walker, 0.0)
	check("a hit without a push does nothing", rule.souls.is_empty())
	_push(walker)
	horde.agents.healths[walker] = 1.0
	var souls: int = player.souls.current
	_push(walker)
	await frames(3)
	check("the soul of a dead body is loosed, not counted", rule.orphan_count == 1 and SoulFlights.of(player).count_loose() >= 1 and player.souls.current == souls)
	player.traits.remove(&"out_of_body")
	await frames(3)
	check("without the Fusion the rule is gone", rule == null)


func _test_limits() -> void:
	section("The limits")
	await _reset()
	var foe: Foe = Foe.from_swarm(horde, _spawn_marked(GROUND + Vector3(0.0, 0.0, -3.0)))
	_push(foe.get_index())
	await frames(130)
	_push(foe.get_index())
	await frames(2)
	check("once in four seconds", rule.souls.is_empty() and horde.bodies.has(foe.get_index(), HordeBodies.Flag.FLYING))
	await clear_horde()
	for n in 60:
		_spawn_marked(GROUND + Vector3(n % 10 * 1.2 - 5.4, 0.0, -4.0 - n / 10 * 1.2))
	for index in horde.get_count():
		_push(index)
	check("40 at once", rule.souls.size() == OutOfBodyRule.MOST, "%d" % rule.souls.size())
	await frames(140)
	check("all come home", rule.souls.is_empty())
	# The crowd walks through an empty body.
	await clear_horde()
	var body: int = _spawn_marked(GROUND + Vector3(0.0, 0.0, -4.0))
	var walker: Foe = Foe.from_swarm(horde, spawn_tough(GROUND + Vector3(0.0, 0.0, -5.2)))
	_push(body)
	var aside: float = 0.0
	for n in 90:
		await physics_frame
		aside = maxf(aside, absf(walker.get_position().x))
	check("the ranks behind walk through it", walker.get_position().z > GROUND.z - 3.6 and aside < 0.15, "%s %.2f" % [walker.get_position(), aside])


func _test_tough() -> void:
	section("Heavy enemies and bosses")
	await _reset()
	var brute: int = _spawn_brute(GROUND + Vector3(0.0, 0.0, -4.0))
	marks.mark(brute, 60.0)
	_push(brute)
	await frames(5)
	check("a Brute stands empty", horde.status.shock.is_open(brute) and rule.souls.size() == 1)
	await frames(60)
	check("for one second", rule.souls.is_empty() and not horde.status.shock.is_open(brute))
	await clear_horde()
	var knight: BigEnemy = await _spawn_knight(GROUND + Vector3(0.0, 0.0, -5.0))
	marks.mark_boss(knight, 60.0)
	var behind: int = _spawn_still(GROUND + Vector3(0.0, 0.0, -9.0))
	knight.take_hit(_make_push(10.0), Vector3.FORWARD)
	check("the soul of a boss flies", rule.souls.size() == 1)
	var before: float = knight.health.get_current_health()
	await frames(130)
	check("through those behind it, and home", marks.is_marked(behind) and rule.souls.is_empty() and knight.health.get_current_health() < before)
	knight.free()


func _test_straight_through() -> void:
	section("Straight Through")
	await _reset()
	for n in 3:
		await clear_horde()
		for m in 8:
			_spawn_marked(GROUND + Vector3(0.0, 0.0, -3.0 - m * 1.5))
		remove_abilities()
		TrainingBuild.set_ability(player, &"psychic_bolt", 3, 0, 1, true)
		var ability: Ability = player.loadout.get_abilities()[0]
		ability._cooldown_left = 0.0
		var count: int = rule.knock_count
		await frames(3)
		ability._cooldown_left = 100.0
		await frames(70)
		check("bolt %d takes six souls or more" % (n + 1), rule.knock_count - count >= 6, "%d" % (rule.knock_count - count))


func _test_ghost_stones() -> void:
	section("Ghost Stones")
	await _reset()
	TrainingBuild.set_ability(player, &"debris_storm", 3, 0, 1, true)
	var storm: DebrisStorm = player.loadout.get_abilities()[0] as DebrisStorm
	for n in 3:
		await clear_horde()
		await place(GROUND)
		for m in 14:
			_spawn_marked(GROUND + Vector3(cos(m * 0.45), 0.0, sin(m * 0.45)) * 3.0)
		Input.action_press("move_forward")
		await frames(20)
		for index in horde.get_count():
			rule.take(index, horde.agents.positions[index] - player.global_position)
		var joins: bool = await _wait_for(func() -> bool: return storm._ghosts.count() == GhostStones.MOST, 60)
		check("run %d: ten souls join the circle" % (n + 1), joins, "%d" % storm._ghosts.count())
		var held: LooseSoul = storm._ghosts._held[0] if joins else null
		storm._fling_wait = 0.0
		Input.action_release("move_forward")
		Input.action_press("move_back")
		check("a sharp turn flings them", await _wait_for(func() -> bool: return held != null and held.leg == LooseSoul.Leg.FLUNG, 60))
		Input.action_release("move_back")
		check("and they fly home", await _wait_for(func() -> bool: return rule.souls.is_empty(), 200))


func _test_loose_anchor() -> void:
	section("Loose Anchor")
	await _reset()
	for n in 3:
		await clear_horde()
		var brute: int = _spawn_brute(GROUND + Vector3(0.0, 0.0, -4.0))
		for m in 5:
			_spawn_still(GROUND + Vector3(m * 0.9 - 1.8, 0.0, -2.8))
		remove_abilities()
		TrainingBuild.set_ability(player, &"soul_chains", 3, 0, 1, true)
		var ability: Ability = player.loadout.get_abilities()[0]
		ability._cooldown_left = 0.0
		await frames(5)
		ability._cooldown_left = 100.0
		var chain: SoulChain = arena.get_tree().get_first_node_in_group(SoulChain.GROUP) as SoulChain
		var foe: Foe = Foe.from_swarm(horde, brute)
		_push(brute)
		await frames(30)
		var far: float = _get_mean_z(chain)
		check("pull %d: the shackled are dragged after the soul" % (n + 1), far < GROUND.z - 6.5, "%.1f" % far)
		await frames(45)
		check("and back again", _get_mean_z(chain) > far + 2.0 and foe.is_alive(), "%.1f" % _get_mean_z(chain))
		chain.free()


func _test_soul_flail() -> void:
	section("Soul Flail")
	await _reset()
	for n in 3:
		await clear_horde()
		var brute: int = _spawn_brute(GROUND + Vector3(0.0, 0.0, -7.0))
		for m in 24:
			_spawn_still(GROUND + Vector3(0.0, 0.0, -7.0) + Vector3(cos(m * 0.52), 0.0, sin(m * 0.52)) * (3.0 + m % 3))
		remove_abilities()
		give(&"soul_flail")
		var ability: Ability = player.loadout.get_abilities()[0]
		ability._cooldown_left = 0.0
		await frames(3)
		ability._cooldown_left = 100.0
		check("swing %d grips the toughest" % (n + 1), rule.get_soul(horde.agents.serials[brute]) != null)
		await frames(150)
		var hurt: int = 0
		for index in horde.get_count():
			if index != brute and horde.agents.healths[index] < TOUGH:
				hurt += 1
		check("it strikes the crowd around it", hurt >= 15, "%d of 24" % hurt)
		check("and the soul goes home", await _wait_for(func() -> bool: return rule.get_soul(horde.agents.serials[brute]) == null, 90))


func _test_exorcism() -> void:
	section("Exorcism")
	await _reset()
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"exorcism"))
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	for n in 3:
		await clear_horde()
		for m in 50:
			_spawn_still(GROUND + ahead * (3.0 + floorf(m / 6.0)) + ahead.cross(Vector3.UP) * (m % 6 - 2.5) * 0.9)
		var behind: int = _spawn_still(GROUND - ahead * 3.0)
		await frames(3)
		_press()
		await frames(3)
		check("push %d empties 40, Marked or not" % (n + 1), rule.souls.size() == 40, "%d" % rule.souls.size())
		check("not behind the player", not rule.is_empty(horde.agents.serials[behind]))
		await frames(100)
		var furthest: float = rule.souls.map(func(soul: LooseSoul) -> float: return soul.place.distance_to(soul.start)).max()
		check("twice as far", furthest > 12.0, "%.1f" % furthest)
		var homes: int = rule.home_count
		await _wait_for(func() -> bool: return rule.home_count > homes, 90)
		check("all home at the same moment", rule.home_count - homes == 40, "%d" % (rule.home_count - homes))


func _test_class_line() -> void:
	section("The class line")
	for tier: int in [1, 3, 5]:
		await _reset()
		TrainingBuild.set_class(player, &"soulthrower", tier)
		var body: Foe = Foe.from_swarm(horde, _spawn_marked(GROUND + Vector3(0.0, 0.0, -4.0)))
		_push(body.get_index())
		await frames(4)
		Input.action_press("move_forward")
		var is_renewed: bool = await _wait_for(func() -> bool: return rule.souls.is_empty() or rule.souls[0].is_renewed, 70)
		is_renewed = is_renewed and not rule.souls.is_empty()
		Input.action_release("move_forward")
		check("tier %d: running through sends it out again: %s" % [tier, tier >= 3], is_renewed == (tier >= 3))
		await clear_horde()
		await place(GROUND)
		var first: int = _spawn_marked(GROUND + Vector3(0.0, 0.0, -4.0))
		for n in 5:
			_spawn_still(GROUND + Vector3(n - 2.0, 0.0, -6.0))
		_push(first)
		var count: int = rule.knock_count
		horde.agents.healths[first] = 1.0
		_push(first)
		await frames(4)
		var wanted: int = 3 if tier == 5 else 0
		check("tier %d: a body that dies empty empties %d more" % [tier, wanted], rule.knock_count - count == wanted, "%d" % (rule.knock_count - count))
	check("it ends as The Hollowing", player.classes.get_display_name() == "The Hollowing")
	check("it carries Exorcism", player.skills.get_skill(SkillSlots.Slot.PRIMARY).definition.id == &"exorcism")


# --- Help -------------------------------------------------------------------

func _push(index: int, force: float = 10.0) -> void:
	horde.damage_agent(index, _make_push(force), Vector3.FORWARD)


func _make_push(force: float) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.school = Schools.School.FORCE
	hit.damage = 10.0
	hit.force = force
	hit.throws = force > 0.0
	return hit


func _get_mean_z(chain: SoulChain) -> float:
	var sum: float = 0.0
	for foe in chain.get_prisoners():
		sum += foe.get_position().z
	return sum / maxf(chain.get_prisoners().size(), 1.0)

func _press() -> void:
	player.skills.get_skill(SkillSlots.Slot.PRIMARY).make_ready()
	player.skills.press(SkillSlots.Slot.PRIMARY)


func _wait_for(is_done: Callable, most: int) -> bool:
	for n in most:
		if is_done.call():
			return true
		await physics_frame
	return is_done.call()


func _spawn_still(at: Vector3) -> int:
	var index: int = spawn_tough(at)
	horde.agents.speeds[index] = 0.0
	return index


func _spawn_marked(at: Vector3) -> int:
	var index: int = _spawn_still(at)
	marks.mark(index, 60.0)
	return index


func _spawn_brute(at: Vector3) -> int:
	horde.spawn(1, at)
	var index: int = horde.get_count() - 1
	horde.agents.healths[index] = TOUGH
	horde.agents.max_healths[index] = TOUGH
	horde.agents.speeds[index] = 0.0
	return index


func _spawn_knight(at: Vector3) -> BigEnemy:
	var knight: BigEnemy = (load("res://scenes/enemies/knight.tscn") as PackedScene).instantiate() as BigEnemy
	knight.position = at
	arena.add_child(knight)
	knight.get_node("AI").set_physics_process(false)
	await frames(2)
	return knight


func _reset() -> void:
	remove_abilities()
	TrainingBuild.clear_class(player)
	await clear_horde()
	player.traits.remove(&"out_of_body")
	await frames(3)
	TrainingBuild.unlock_fusion(player, &"out_of_body")
	player.traits.add(&"out_of_body")
	await place(GROUND)
