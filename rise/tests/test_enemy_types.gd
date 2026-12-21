extends "res://tests/test_harness.gd"
## Checks for the enemy roles beyond the Grunt: Chaser, Brute and the boss.

const OPEN_FLOOR: Vector3 = Vector3(0.0, 0.2, 14.0)
const CHASER_SCENE: String = "res://scenes/enemies/chaser.tscn"
const BRUTE_SCENE: String = "res://scenes/enemies/brute.tscn"
const BOSS_SCENE: String = "res://scenes/bosses/warden.tscn"

var _player_health: HealthComponent


func _run_tests() -> void:
	_player_health = player.get_node("Health")
	await _test_chaser()
	await _test_brute()
	await _test_boss()


func _test_chaser() -> void:
	section("chaser")
	await place(OPEN_FLOOR)
	var start: Vector3 = OPEN_FLOOR + Vector3(0.0, 0.0, -13.0)
	var chaser: EnemyBody = await spawn_enemy(CHASER_SCENE, start)
	await frames(60)
	var moved: Vector3 = chaser.global_position - start
	check("it runs faster than a Grunt", moved.length() > 4.5, "moved=%.1f m in 1 s" % moved.length())
	check("it swings out to the side instead of running straight in", absf(moved.x) > 0.5, "sideways=%.2f m" % moved.x)

	var health_before: float = _player_health.get_current_health()
	await frames(240)
	check("it still reaches the player and lands a hit", _player_health.get_current_health() < health_before)
	chaser.free()


func _test_brute() -> void:
	section("brute")
	await place(OPEN_FLOOR)
	var brute: EnemyBody = await spawn_enemy(BRUTE_SCENE, OPEN_FLOOR + Vector3(0.0, 0.0, -2.0), false)
	var ai: MeleeEnemyAI = brute.get_node("AI")
	var health: HealthComponent = brute.get_node("Health")
	var start: Vector3 = brute.global_position
	await attack_and_wait()
	check("a sword hit hurts it but does not stagger it", health.get_ratio() < 1.0 and ai.get_state() != MeleeEnemyAI.State.STAGGER)
	check("it is pushed back much less than a Grunt", brute.global_position.distance_to(start) < 0.1, "moved=%.2f m" % brute.global_position.distance_to(start))
	brute.free()


func _test_boss() -> void:
	section("boss")
	await place(OPEN_FLOOR)
	# Plenty of health, so the player survives three boss attacks standing still.
	_player_health.max_health = 1000.0
	# The boss starts with its brain off, so the test hears its first attack.
	var boss: EnemyBody = await spawn_enemy(BOSS_SCENE, OPEN_FLOOR + Vector3(0.0, 0.0, -3.0), false)
	var ai: BossAI = boss.get_node("AI")
	var attack_order: Array[String] = []
	(boss.get_node("MeleeAttacker") as MeleeAttacker).windup_started.connect(func(_step: MeleeAttackStep) -> void: attack_order.append("normal"))
	(boss.get_node("ShockwaveAttacker") as MeleeAttacker).windup_started.connect(func(_step: MeleeAttackStep) -> void: attack_order.append("shockwave"))

	ai.set_physics_process(true)
	var waited: int = 0
	while attack_order.size() < 3 and waited < 900:
		await physics_frame
		waited += 1
	check("every third boss attack is a shockwave", attack_order == ["normal", "normal", "shockwave"], "order=%s" % str(attack_order))

	var health_before: float = _player_health.get_current_health()
	while (boss.get_node("ShockwaveAttacker") as MeleeAttacker).is_attacking():
		await physics_frame
	check("the shockwave hits a player standing next to the boss", _player_health.get_current_health() < health_before)

	var speed_before: float = ai.move_speed
	var boss_health: HealthComponent = boss.get_node("Health")
	boss_health.take_damage(boss_health.max_health * 0.55)
	check("below half health the boss enters phase two and speeds up", ai.is_phase_two() and ai.move_speed > speed_before and ai.shockwave_every == ai.phase_two_shockwave_every)
	boss.free()
