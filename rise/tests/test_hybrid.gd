extends "res://tests/test_harness.gd"
## Hybrid combat checks: the automatic orbiting blade and the ground slam.
## Targets are Grunts with their AI switched off, so they stand still.

const OPEN_FLOOR: Vector3 = Vector3(0.0, 0.2, 14.0)


func _run_tests() -> void:
	await _test_orbiting_blade()
	await _test_ground_slam()


func _get_health(grunt: EnemyBody) -> HealthComponent:
	return grunt.get_node("Health") as HealthComponent


func _test_orbiting_blade() -> void:
	section("orbiting blade")
	await place(OPEN_FLOOR)
	# One target on the blade's path, one well outside it.
	var on_path: EnemyBody = await spawn_grunt(OPEN_FLOOR + Vector3(blades.orbit_radius, 0.0, 0.0), false)
	var outside: EnemyBody = await spawn_grunt(OPEN_FLOOR + Vector3(blades.orbit_radius + 3.0, 0.0, 0.0), false)
	var health: HealthComponent = _get_health(on_path)
	var ai: MeleeEnemyAI = on_path.get_node("AI")

	blades.set_physics_process(true)
	# Two full circles, with no input from the player.
	var seconds_per_circle: float = 360.0 / blades.orbit_speed_degrees
	await frames(int(seconds_per_circle * 2.0 * 60.0))
	blades.set_physics_process(false)

	var hits: int = roundi((health.max_health - health.get_current_health()) / blades.damage)
	check("the blade damages an enemy on its path with no input", hits >= 1, "hits=%d" % hits)

	# Two fast blades must land more hits than one slow blade. With one
	# shared cooldown per enemy they did not.
	var slow_hits: int = hits
	health.max_health = 1000.0
	var health_before: float = health.get_current_health()
	blades.blade_count = 2
	blades.orbit_speed_degrees *= 2.0
	blades.set_physics_process(true)
	await frames(int(seconds_per_circle * 2.0 * 60.0))
	blades.set_physics_process(false)
	var fast_hits: int = roundi((health_before - health.get_current_health()) / blades.damage)
	check("more blades and a faster orbit land more hits", fast_hits >= slow_hits * 2, "hits %d -> %d" % [slow_hits, fast_hits])
	blades.orbit_speed_degrees /= 2.0
	blades.blade_count = 1
	check("it hits once per pass, not on every tick", hits <= 3, "hits=%d" % hits)
	check("it does not stagger the enemy", ai.get_state() != MeleeEnemyAI.State.STAGGER)
	check("an enemy outside the orbit is not hit", _get_health(outside).get_ratio() == 1.0)
	on_path.free()
	outside.free()


func _test_ground_slam() -> void:
	section("ground slam")
	await place(OPEN_FLOOR)
	var near: EnemyBody = await spawn_grunt(OPEN_FLOOR + Vector3(-2.0, 0.0, 0.0), false)
	var behind: EnemyBody = await spawn_grunt(OPEN_FLOOR + Vector3(0.0, 0.0, 2.5), false)
	var far: EnemyBody = await spawn_grunt(OPEN_FLOOR + Vector3(6.0, 0.0, 0.0), false)
	var near_start_x: float = near.global_position.x

	ability.request()
	await frames(3)
	check("pressing the ability starts the slam", ability.is_active())
	while ability.is_active():
		await physics_frame

	var expected_health: float = _get_health(near).max_health - ability.attack.damage
	check("the slam damages enemies all around the player", is_equal_approx(_get_health(near).get_current_health(), expected_health) and is_equal_approx(_get_health(behind).get_current_health(), expected_health))
	check("it knocks them away from the player", near.global_position.x < near_start_x - 0.5, "moved=%.2f m" % (near.global_position.x - near_start_x))
	check("an enemy outside the radius is not hit", _get_health(far).get_ratio() == 1.0)

	ability.request()
	await frames(20)
	check("the cooldown blocks a second slam", not ability.is_active() and ability.get_cooldown_left() > 0.0, "cooldown_left=%.1f s" % ability.get_cooldown_left())
	near.free()
	behind.free()
	far.free()
