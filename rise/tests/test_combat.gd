extends "res://tests/test_harness.gd"
## Player sword checks: hit detection, combo order, range, walls, dodge cancel.
## Targets are Grunts with their AI switched off, so they stand still.

const OPEN_FLOOR: Vector3 = Vector3(0.0, 0.2, 14.0)
## Distance in front of the player where the sword reliably reaches.
const IN_REACH: float = 1.5


func _run_tests() -> void:
	await _test_attack_input()
	await _test_single_hit()
	await _test_full_combo_kills()
	await _test_combo_resets_after_a_pause()
	await _test_aim_assist()
	await _test_wall_blocks_hit()
	await _test_dodge_cancels_attack()


## Puts the player on open floor, facing north (-Z).
func _place_facing_north() -> void:
	await place(OPEN_FLOOR)
	await hold("move_forward", 0.4)
	release_all()
	await frames(20)


func _spawn_dummy(offset_from_player: Vector3) -> EnemyBody:
	var position: Vector3 = player.global_position + offset_from_player
	position.y = 0.1
	return await spawn_grunt(position, false)


func _get_health(grunt: EnemyBody) -> HealthComponent:
	return grunt.get_node("Health") as HealthComponent


func _test_attack_input() -> void:
	section("attack input")
	await _place_facing_north()
	# Headless mode cannot capture the mouse, so this click counts as the
	# "click to take the mouse back" click. It must not also attack.
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	Input.parse_input_event(click)
	await frames(5)
	check("a click that recaptures the mouse does not attack", not combat.is_attacking())

	var press: InputEventAction = InputEventAction.new()
	press.action = "attack_primary"
	press.pressed = true
	Input.parse_input_event(press)
	await frames(5)
	check("the attack_primary action starts an attack", combat.is_attacking())
	while combat.is_attacking():
		await physics_frame
	await frames(int((combat.weapon.chain_window + 0.2) * 60.0))


func _test_single_hit() -> void:
	section("single hit")
	await _place_facing_north()
	var dummy: EnemyBody = await _spawn_dummy(Vector3(0.0, 0.0, -IN_REACH))
	var health: HealthComponent = _get_health(dummy)
	var start_z: float = dummy.global_position.z
	var first_step: MeleeAttackStep = combat.weapon.combo_steps[0]

	var hits: Array[HitInfo] = []
	var attacker: MeleeAttacker = combat.get_node("MeleeAttacker")
	attacker.hit_landed.connect(func(_hurtbox: Hurtbox, hit: HitInfo) -> void: hits.append(hit))

	await attack_and_wait()
	check("one swing hits the target exactly once", hits.size() == 1, "hits=%d" % hits.size())
	check("the target loses the step's damage", is_equal_approx(health.get_current_health(), health.max_health - first_step.damage), "health=%.1f" % health.get_current_health())
	check("the hit pushes the target away", dummy.global_position.z < start_z - 0.05, "moved=%.2f" % (dummy.global_position.z - start_z))
	dummy.free()


func _test_full_combo_kills() -> void:
	section("full combo")
	await _place_facing_north()
	var dummy: EnemyBody = await _spawn_dummy(Vector3(0.0, 0.0, -IN_REACH))
	var health: HealthComponent = _get_health(dummy)
	var ai: MeleeEnemyAI = dummy.get_node("AI")

	var step_order: Array[int] = []
	combat.attack_started.connect(func(_step: MeleeAttackStep, index: int) -> void: step_order.append(index))
	for i in 3:
		await attack_and_wait()

	check("three presses run steps 0, 1, 2 in order", step_order == [0, 1, 2], str(step_order))
	check("the combo wraps back to the first step", combat.get_next_step_index() == 0)
	check("a full combo kills a Grunt", health.is_dead() and ai.get_state() == MeleeEnemyAI.State.DEAD, "health=%.1f" % health.get_current_health())

	await frames(int((ai.corpse_time + 0.3) * 60.0))
	check("the dead Grunt is removed", not is_instance_valid(dummy))


func _test_combo_resets_after_a_pause() -> void:
	section("combo reset")
	await _place_facing_north()
	await attack_and_wait()
	check("after one attack the next step is 1", combat.get_next_step_index() == 1)
	await frames(int((combat.weapon.chain_window + 0.2) * 60.0))
	check("waiting past the chain window resets to step 0", combat.get_next_step_index() == 0)


func _test_aim_assist() -> void:
	section("aim assist")
	var targeting: PlayerTargeting = player.get_node("Targeting")
	await _place_facing_north()
	var far_dummy: EnemyBody = await _spawn_dummy(Vector3(0.0, 0.0, -(targeting.lock_range + 2.0)))
	await attack_and_wait()
	check("an enemy beyond lock range is not targeted or hit", _get_health(far_dummy).get_ratio() == 1.0 and player.get_facing_direction().dot(Vector3.FORWARD) > 0.99)
	far_dummy.free()
	await frames(40)

	# An enemy behind the player, too far for the sword without a step.
	var behind_dummy: EnemyBody = await _spawn_dummy(Vector3(0.0, 0.0, 3.0))
	await attack_and_wait()
	check("the attack turns to the nearest enemy", player.get_facing_direction().dot(Vector3.BACK) > 0.99)
	check("the player steps up to it and the hit lands", _get_health(behind_dummy).get_ratio() < 1.0, "gap=%.2f m" % targeting.get_distance_to(behind_dummy.get_node("Hurtbox")))
	behind_dummy.free()


func _test_wall_blocks_hit() -> void:
	section("walls")
	# The corridor's north wall runs from z = -2.0 to z = -1.5. The player
	# stands outside it and swings south at a target just inside.
	await place(Vector3(-19.0, 0.2, -2.6), 180.0)
	await hold("move_forward", 0.4)
	release_all()
	await frames(20)
	var dummy: EnemyBody = await spawn_grunt(Vector3(-19.0, 0.1, -1.05), false)
	var gap: float = absf(dummy.global_position.z - player.global_position.z)

	await attack_and_wait()
	check("the target is close enough to reach", gap < IN_REACH, "gap=%.2f" % gap)
	check("a target behind a wall is not hit", _get_health(dummy).get_ratio() == 1.0)
	dummy.free()


func _test_dodge_cancels_attack() -> void:
	section("dodge cancel")
	await _place_facing_north()
	var dummy: EnemyBody = await _spawn_dummy(Vector3(0.0, 0.0, -IN_REACH))

	combat.request_attack()
	await frames(3)
	check("the attack is in its windup", combat.is_attacking())
	await tap("dodge")
	await frames(2)
	check("dodging cancels the attack", player.is_dodging() and not combat.is_attacking())
	await frames(40)
	check("a cancelled attack never hits", _get_health(dummy).get_ratio() == 1.0)
	dummy.free()
