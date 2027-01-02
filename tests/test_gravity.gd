extends "res://tests/test_harness.gd"
## Tests how every Gravity move begins, as its card is first picked.
## Run with: tests/run_all.sh gravity

const OPEN_GROUND: Vector3 = Vector3(0.0, 0.0, 3.0)


func _run_tests() -> void:
	if wants("push"):
		await _test_push()
	if wants("crush"):
		await _test_crush()
	if wants("pulse"):
		await _test_pulse()
	if wants("area"):
		await _test_area()
	if wants("zero"):
		await _test_zero()
	if wants("collision"):
		await _test_collision()
	if wants("sideways"):
		await _test_sideways()


func _test_push() -> void:
	section("Force Push")
	await _reset()
	var near: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
	var beside: int = spawn_tough(OPEN_GROUND + Vector3(0.7, 0.0, -4.4))
	horde.agents.speeds.fill(0.0)
	var ability: Ability = TrainingBuild.set_ability(player, &"force_push", 0, 0, 1)
	ability.set("_cooldown_left", 0.1)
	var start: Vector3 = horde.get_agent_position(near)
	for n in 60:
		await frames(1)
		if horde.get_agent_health(near) < TOUGH:
			break
	ability.set("_cooldown_left", 99.0)
	check("it hits one enemy, not the one beside it", horde.get_agent_health(near) < TOUGH and horde.get_agent_health(beside) >= TOUGH)
	await frames(60)
	var back: float = start.z - horde.get_agent_position(near).z
	check("and knocks it back", back > 2.0, "%.1f m" % back)


func _test_crush() -> void:
	section("Force Crush")
	await _reset()
	for n in 8:
		spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -8.0) + Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 8.0) * 2.8)
	horde.agents.speeds.fill(0.0)
	var before: float = _get_spread()
	_use(&"force_crush")
	await frames(120)
	check("it pulls a group together", _get_spread() < before * 0.5, "%.1f m to %.1f m" % [before, _get_spread()])
	await frames(90)
	var lost: float = TOUGH - horde.get_agent_health(0)
	check("and hurts it a little", lost > 0.0 and lost < 15.0, "lost %.1f" % lost)


func _test_pulse() -> void:
	section("Pulse")
	await _reset()
	var close: int = spawn_tough(OPEN_GROUND + Vector3(1.6, 0.0, 0.0))
	horde.agents.speeds.fill(0.0)
	_use(&"gravity_pulse")
	await frames(70)
	var away: float = horde.get_agent_position(close).distance_to(OPEN_GROUND)
	check("one close enemy sets it off, and is thrown away", away > 4.0, "%.1f m" % away)
	check("and hurt", horde.get_agent_health(close) < TOUGH)


func _test_area() -> void:
	section("Gravity Area")
	await _reset()
	var inside: int = spawn_tough(OPEN_GROUND + Vector3(2.4, 0.0, 0.0))
	var outside: int = spawn_tough(OPEN_GROUND + Vector3(8.0, 0.0, 0.0))
	horde.agents.speeds.fill(0.0)
	_use(&"gravity_area")
	await frames(40)
	check("it hurts those inside, and nobody else", horde.get_agent_health(inside) < TOUGH and horde.get_agent_health(outside) >= TOUGH)
	check("and slows them", is_equal_approx(horde.agents.move_scales[inside], 0.65), "%.2f of their speed" % horde.agents.move_scales[inside])
	remove_abilities()
	await frames(70)
	check("the weight goes when they are out of it", is_equal_approx(horde.agents.move_scales[inside], 1.0))


func _test_zero() -> void:
	section("Zero Gravity")
	await _reset()
	var near: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -4.0))
	var beside: int = spawn_tough(OPEN_GROUND + Vector3(0.9, 0.0, -4.5))
	horde.agents.speeds.fill(0.0)
	var ability: Ability = _use(&"zero_gravity")
	var highest: float = 0.0
	for n in 110:
		await frames(1)
		highest = maxf(highest, horde.get_agent_position(near).y)
		if highest > 0.0:
			ability.set("_cooldown_left", 99.0)
	check("one enemy floats up", highest > 1.8 and horde.get_agent_position(beside).y < 0.1, "%.1f m" % highest)
	check("and is slammed down", horde.get_agent_position(near).y < 0.1 and horde.get_agent_health(near) < TOUGH, "lost %.0f" % (TOUGH - horde.get_agent_health(near)))
	check("the one beside it is not hurt", horde.get_agent_health(beside) >= TOUGH)


func _test_collision() -> void:
	section("Collision")
	await _reset()
	var left: int = spawn_tough(OPEN_GROUND + Vector3(-4.0, 0.0, -5.0))
	var right: int = spawn_tough(OPEN_GROUND + Vector3(4.0, 0.0, -5.0))
	var other: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, 9.0))
	horde.agents.speeds.fill(0.0)
	var ability: Ability = _use(&"collision")
	await frames(20)
	ability.set("_cooldown_left", 99.0)
	await frames(50)
	var gap: float = horde.get_agent_position(left).distance_to(horde.get_agent_position(right))
	check("two enemies are yanked together", gap < 3.0, "8.0 m to %.1f m" % gap)
	check("the crash hurts both, and nobody else", horde.get_agent_health(left) < TOUGH and horde.get_agent_health(right) < TOUGH and horde.get_agent_health(other) >= TOUGH)


func _test_sideways() -> void:
	section("Horizontal Gravity")
	await _reset()
	var near: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -3.0))
	var beside: int = spawn_tough(OPEN_GROUND + Vector3(3.5, 0.0, -3.0))
	horde.agents.speeds.fill(0.0)
	var ability: Ability = _use(&"horizontal_gravity")
	await frames(20)
	ability.set("_cooldown_left", 99.0)
	await frames(90)
	var fallen: float = OPEN_GROUND.z - 3.0 - horde.get_agent_position(near).z
	check("with a clear way it falls far, away from the player", fallen > 8.0 and horde.get_agent_health(near) < TOUGH, "%.1f m" % fallen)
	check("the one beside it is left alone", horde.get_agent_health(beside) >= TOUGH)

	await _reset()
	near = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -3.0))
	var behind: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -7.0))
	var last: int = spawn_tough(OPEN_GROUND + Vector3(0.0, 0.0, -11.0))
	horde.agents.speeds.fill(0.0)
	ability = _use(&"horizontal_gravity")
	await frames(20)
	ability.set("_cooldown_left", 99.0)
	await frames(90)
	check("it falls into one enemy and stops there", horde.get_agent_health(near) < TOUGH and horde.get_agent_health(behind) < TOUGH and horde.get_agent_health(last) >= TOUGH)


## Gives a move as its first card does, and lets it fire once.
func _use(id: StringName) -> Ability:
	var ability: Ability = TrainingBuild.set_ability(player, id, 0, 0, 1)
	ability.set("_cooldown_left", 0.1)
	return ability


## How far the enemies stand from their middle.
func _get_spread() -> float:
	var middle: Vector3 = Vector3.ZERO
	for n in horde.get_count():
		middle += horde.get_agent_position(n) / horde.get_count()
	var total: float = 0.0
	for n in horde.get_count():
		total += horde.get_agent_position(n).distance_to(middle)
	return total / horde.get_count()


func _reset() -> void:
	release_all()
	remove_abilities()
	TrainingBuild.clear_class(player)
	await clear_horde()
	await place(OPEN_GROUND)
