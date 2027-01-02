extends "res://tests/blade_harness.gd"
## Tests the seven rebuilt Blade moves in schools/blade/: every tier and form, how
## each begins, and what its tiers add.
## Run with: tests/run_all.sh blade blade_moves

## A new move waits for 36 ticks before it does anything.
const FIRST_STROKE: int = 60
const MOVES: Array[StringName] = [
	&"severing_slash", &"crescent_slash", &"piercing_thrust", &"blade_orbit",
	&"flying_sword", &"blade_barrage", &"sword_rain"]


func _run_tests() -> void:
	await _test_every_tier(MOVES)
	await _test_beginnings()
	await _test_severing_slash()
	await _test_blade_orbit()
	await _test_piercing_thrust()
	await _test_swords()


func _test_beginnings() -> void:
	section("How they begin")
	for id in MOVES:
		await _begin(id)
		check("%s has no school's colour" % id, BladePaint.of(_get_move()) == Schools.School.BLADE)
	await _begin(&"flying_sword")
	await frames(3)
	check("Flying Sword is one sword", _get_move().get_children().filter(func(node: Node) -> bool: return node is GuardSword).size() == 1)
	await _begin(&"blade_barrage")
	check("Blade Barrage shoots one sword", await _count_most("BarrageSword", 60) == 1)
	await _begin(&"sword_rain")
	check("Sword Rain drops one sword", await _count_most("RainSword", 60) == 1)


func _test_severing_slash() -> void:
	section("Severing Slash")
	await _reset()
	for n in 6:
		_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -4.0 - n))
	give(&"severing_slash")
	await frames(FIRST_STROKE + 15)
	check("it flies out and cuts the first one only", _count_hurt() == 1, "%d of 6" % _count_hurt())
	remove_abilities()

	await _reset()
	for n in 8:
		horde.agents.healths[_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -4.0 - n))] = 1.0
	give(&"severing_slash", 1)
	await frames(FIRST_STROKE + 15)
	silence_abilities()
	check("Follow Through: a kill lets it fly on", horde.get_count() == 6, "%d of 8 left" % horde.get_count())
	remove_abilities()

	await _reset()
	for n in 5:
		spawn_tough(Vector3(0.0, 0.0, -2.0 - n))
	give(&"severing_slash", 4, 0, 26)
	await frames(100)
	check("Ankle Cut fells healthy enemies", _count_flag(HordeBodies.Flag.FELLED) > 0, "%d felled" % _count_flag(HordeBodies.Flag.FELLED))
	remove_abilities()

	await _reset()
	spawn_tough(Vector3(0.0, 0.0, -2.0))
	give(&"severing_slash", 5)
	await frames(60)
	var endless: int = get_tree().get_nodes_in_group(SlashWave.ENDLESS_GROUP).size()
	check("Endless Edge keeps at most six waves", endless > 0 and endless <= 6, "%d flying" % endless)
	remove_abilities()


func _test_blade_orbit() -> void:
	section("Blade Orbit")
	# The slashes of Endless Edge have to land first.
	await frames(270)
	await _reset()
	for n in 8:
		_spawn_still(OPEN_GROUND + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 8.0) * 2.2)
	var far: int = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -7.0))
	give(&"blade_orbit")
	await frames(FIRST_STROKE)
	check("one slash cuts everyone round the player", _count_hurt() == 8, "%d of 8" % _count_hurt())
	check("and nobody outside the circle", horde.get_agent_health(far) == TOUGH)
	check("no sword is seen", _get_move().find_children("*", "SpiritSword", true, false).is_empty())
	remove_abilities()

	await _reset()
	var away: int = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -9.0))
	give(&"blade_orbit", 3)
	await frames(FIRST_STROKE)
	check("Homing Steel goes round somebody far away", horde.get_agent_health(away) < TOUGH)
	remove_abilities()

	await _reset()
	for n in 6:
		_spawn_still(Vector3(6.0 * cos(n), 0.0, 3.0 + 6.0 * sin(n)))
	give(&"blade_orbit", 4)
	await frames(130)
	check("Steel Blossom takes arms and legs", _count_flag(HordeBodies.Flag.FELLED) >= 5, "%d of 6 felled" % _count_flag(HordeBodies.Flag.FELLED))
	var clipped: float = ArrowGuard.clip(self, Vector3(20.0, 1.2, 3.0), Vector3.LEFT, 34.0)
	check("Blade Orbit cuts an arrow", clipped < 19.0, "flew %.1f m" % clipped)
	remove_abilities()


func _test_piercing_thrust() -> void:
	section("Piercing Thrust")
	await _reset()
	for n in 4:
		_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -1.2 - 1.1 * n))
	var beside: int = _spawn_still(OPEN_GROUND + Vector3(2.5, 0.0, -3.0))
	give(&"piercing_thrust")
	await frames(FIRST_STROKE)
	check("it pierces one enemy, the nearest", _count_hurt() == 1 and horde.get_agent_health(0) < TOUGH, "%d of 4" % _count_hurt())
	raise(&"piercing_thrust", "pierce", 3)
	await frames(FIRST_STROKE)
	check("more pierce, and it goes through the line", _count_hurt() == 4, "%d of 4" % _count_hurt())
	check("and nobody beside it", horde.get_agent_health(beside) == TOUGH)
	remove_abilities()


func _test_swords() -> void:
	section("Swords")
	await _reset()
	_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
	_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -6.0))
	give(&"blade_barrage", 1)
	await frames(60)
	check("Skewer: a sword cuts the one behind too", _count_hurt() == 2, "%d of 2" % _count_hurt())
	remove_abilities()

	await _reset()
	var victim: int = _spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -5.0))
	give(&"sword_rain", 1)
	await frames(FIRST_STROKE + 10)
	silence_abilities()
	var hit_once: float = horde.get_agent_health(victim)
	var walker: int = _spawn_still(horde.get_agent_position(victim) + Vector3(0.3, 0.0, 0.3))
	await frames(20)
	check("Sword Rain strikes", hit_once < TOUGH)
	check("Planted: a standing sword cuts who comes to it", horde.get_agent_health(walker) < TOUGH)
	await frames(200)
	check("its swords do not stay for ever", _find_swords("RainSword").is_empty())
	remove_abilities()

	await _reset()
	_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -9.0))
	give(&"flying_sword")
	await frames(70)
	check("Flying Sword leaves those far away alone", _count_hurt() == 0)
	_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -3.0))
	await frames(70)
	check("and cuts who comes close", _count_hurt() == 1)
	remove_abilities()


## Gives one move, new, with one enemy in everybody's reach.
func _begin(id: StringName) -> void:
	remove_abilities()
	await _reset()
	_spawn_still(OPEN_GROUND + Vector3(0.0, 0.0, -2.5))
	give(id)


func _get_move() -> Ability:
	return player.loadout.get_abilities()[0]


func _spawn_still(place: Vector3) -> int:
	var index: int = spawn_tough(place)
	horde.agents.speeds[index] = 0.0
	return index


func _find_swords(type: String) -> Array[Node]:
	return arena.get_children().filter(func(node: Node) -> bool: return node.get_script() != null and (node.get_script() as Script).get_global_name() == type)


## The most there were at once.
func _count_most(type: String, ticks: int) -> int:
	var most: int = 0
	for n in ticks:
		await physics_frame
		most = maxi(most, _find_swords(type).size())
	return most
