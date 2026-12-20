extends "res://tests/test_harness.gd"
## Grunt checks: detection, chase, telegraphed attack, stagger, death.
## Also covers the two arena helpers: the enemy spawner and restart on death.

const OPEN_FLOOR: Vector3 = Vector3(0.0, 0.2, 14.0)

var _player_health: HealthComponent


func _run_tests() -> void:
	_player_health = player.get_node("Health")
	await _test_detection_and_chase()
	await _test_telegraphed_attack()
	await _test_sidestep_avoids_attack()
	await _test_stagger_interrupts_attack()
	await _test_death()
	await _test_spawner_respawns()
	await _test_restart_on_player_death()


func _get_ai(grunt: EnemyBody) -> MeleeEnemyAI:
	return grunt.get_node("AI") as MeleeEnemyAI


func _get_distance(grunt: EnemyBody) -> float:
	return grunt.global_position.distance_to(player.global_position)


## Waits until the Grunt starts its attack. Gives up after 5 seconds.
func _wait_for_attack(grunt: EnemyBody) -> void:
	var ai: MeleeEnemyAI = _get_ai(grunt)
	for i in 300:
		if ai.get_state() == MeleeEnemyAI.State.ATTACK:
			return
		await physics_frame


func _test_detection_and_chase() -> void:
	section("detection and chase")
	await place(OPEN_FLOOR)
	var far_grunt: EnemyBody = await spawn_grunt(Vector3(0.0, 0.1, -8.0))
	var far_start: Vector3 = far_grunt.global_position
	await frames(60)
	check("a Grunt outside detection range stays idle", _get_ai(far_grunt).get_state() == MeleeEnemyAI.State.IDLE and far_grunt.global_position.distance_to(far_start) < 0.05)
	far_grunt.free()

	var near_grunt: EnemyBody = await spawn_grunt(Vector3(0.0, 0.1, 4.0))
	var start_distance: float = _get_distance(near_grunt)
	await frames(60)
	check("a Grunt inside detection range chases", _get_ai(near_grunt).get_state() == MeleeEnemyAI.State.CHASE and _get_distance(near_grunt) < start_distance - 2.0, "distance %.1f -> %.1f" % [start_distance, _get_distance(near_grunt)])
	check("it turns to face the player", (-near_grunt.global_basis.z).dot(Vector3.BACK) > 0.95)
	near_grunt.free()


func _test_telegraphed_attack() -> void:
	section("telegraphed attack")
	await place(OPEN_FLOOR)
	var grunt: EnemyBody = await spawn_grunt(OPEN_FLOOR + Vector3(0.0, 0.0, -3.0))
	var ai: MeleeEnemyAI = _get_ai(grunt)
	var marker: Node3D = grunt.get_node("AttackTelegraph")

	await _wait_for_attack(grunt)
	check("the Grunt stops in attack range and attacks", ai.get_state() == MeleeEnemyAI.State.ATTACK and _get_distance(grunt) <= ai.attack_range + 0.1, "distance=%.2f" % _get_distance(grunt))
	await frames(2)
	check("the warning marker shows during the windup", marker.visible)

	var warning_frames: int = 2
	while _player_health.get_ratio() == 1.0 and warning_frames < 120:
		await physics_frame
		warning_frames += 1
	var warning_seconds: float = warning_frames / 60.0
	check("damage comes only after the full windup", warning_seconds >= ai.attack.windup_time - 0.02, "warning=%.2f s" % warning_seconds)
	check("the player loses the attack's damage", is_equal_approx(_player_health.get_current_health(), _player_health.max_health - ai.attack.damage), "health=%.1f" % _player_health.get_current_health())

	await frames(20)
	check("the marker hides after the hit", not marker.visible)
	grunt.free()


func _test_sidestep_avoids_attack() -> void:
	section("avoiding an attack")
	await place(OPEN_FLOOR)
	var health_before: float = _player_health.get_current_health()
	var grunt: EnemyBody = await spawn_grunt(OPEN_FLOOR + Vector3(0.0, 0.0, -3.0))
	var ai: MeleeEnemyAI = _get_ai(grunt)

	await _wait_for_attack(grunt)
	await hold("move_right", 0.5)
	release_all()
	while ai.get_state() == MeleeEnemyAI.State.ATTACK:
		await physics_frame
	check("stepping aside during the windup avoids the hit", _player_health.get_current_health() == health_before, "health=%.1f" % _player_health.get_current_health())
	grunt.free()


func _test_stagger_interrupts_attack() -> void:
	section("stagger")
	await place(OPEN_FLOOR)
	await hold("move_forward", 0.3)
	release_all()
	var health_before: float = _player_health.get_current_health()
	var grunt: EnemyBody = await spawn_grunt(player.global_position + Vector3(0.0, 0.0, -3.0))
	var ai: MeleeEnemyAI = _get_ai(grunt)
	var attacker: MeleeAttacker = grunt.get_node("MeleeAttacker")

	await _wait_for_attack(grunt)
	await attack_and_wait()
	check("a sword hit staggers the Grunt and stops its attack", ai.get_state() == MeleeEnemyAI.State.STAGGER and not attacker.is_attacking())
	check("the interrupted attack deals no damage", _player_health.get_current_health() == health_before)

	await frames(int((ai.stagger_time + 0.1) * 60.0))
	check("the Grunt recovers from the stagger", ai.get_state() != MeleeEnemyAI.State.STAGGER)
	grunt.free()


func _test_death() -> void:
	section("death")
	await place(OPEN_FLOOR)
	var grunt: EnemyBody = await spawn_grunt(OPEN_FLOOR + Vector3(0.0, 0.0, -3.0))
	var ai: MeleeEnemyAI = _get_ai(grunt)
	var hurtbox: Hurtbox = grunt.get_node("Hurtbox")
	var health: HealthComponent = grunt.get_node("Health")

	health.take_damage(health.max_health)
	check("a Grunt at 0 health is dead and cannot be hit", ai.get_state() == MeleeEnemyAI.State.DEAD and not hurtbox.enabled)
	check("its body no longer blocks movement", grunt.collision_layer == 0)
	await frames(int((ai.corpse_time + 0.3) * 60.0))
	check("it is removed after corpse_time", not is_instance_valid(grunt))


func _test_spawner_respawns() -> void:
	section("enemy spawner")
	await place(OPEN_FLOOR)
	var spawner: TestEnemySpawner = TestEnemySpawner.new()
	spawner.enemy_scene = load(GRUNT_SCENE)
	spawner.respawn_delay = 0.2
	spawner.position = Vector3(0.0, 0.1, -10.0)
	arena.add_child(spawner)
	await frames(5)
	check("the spawner creates one enemy", _count_enemies(spawner) == 1)

	var first_grunt: EnemyBody = spawner.get_child(0) as EnemyBody
	var health: HealthComponent = first_grunt.get_node("Health")
	health.take_damage(health.max_health)
	await frames(int((_get_ai(first_grunt).corpse_time + spawner.respawn_delay + 0.3) * 60.0))
	check("a new enemy appears after the first one dies", _count_enemies(spawner) == 1 and not is_instance_valid(first_grunt))
	spawner.free()


## Dead enemies leave XP orbs next to themselves, so count enemies only.
func _count_enemies(parent: Node) -> int:
	var count: int = 0
	for child: Node in parent.get_children():
		if child is EnemyBody:
			count += 1
	return count


## Runs last because it replaces the whole scene.
func _test_restart_on_player_death() -> void:
	section("restart on player death")
	var restart: RestartOnPlayerDeath = RestartOnPlayerDeath.new()
	restart.restart_delay = 0.2
	arena.add_child(restart)
	get_tree().current_scene = arena
	var old_arena: Node3D = arena

	_player_health.take_damage(_player_health.max_health)
	check("the player dies at 0 health", _player_health.is_dead())
	var death_position: Vector3 = player.global_position
	combat.request_attack()
	Input.action_press("move_back")
	await tap("dodge")
	await frames(10)
	Input.action_release("move_back")
	check("a dead player cannot attack, dodge or walk", not combat.is_attacking() and not dodge.is_active() and player.global_position.distance_to(death_position) < 0.05)
	await frames(50)
	var new_scene: Node = get_tree().current_scene
	var is_new_scene: bool = new_scene != null and new_scene != old_arena
	check("the scene reloads after the player dies", is_new_scene)
	if is_new_scene:
		var new_health: HealthComponent = new_scene.get_node("Player/Health")
		check("the new player starts at full health", new_health.get_ratio() == 1.0)
