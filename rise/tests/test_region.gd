extends "res://tests/test_harness.gd"
## Checks for the Forgotten Wilds region: pathfinding, the side-area shrine,
## and one whole run from the arena waves to the boss.

const REGION_SCENE: String = "res://scenes/regions/forgotten_wilds.tscn"

var _run: RunManager
var _spawner: WaveSpawner
var _gate: Gate
var _waves_seen: int = 0


func _get_scene_path() -> String:
	return REGION_SCENE


## Without the level-up screen, XP picked up mid-test cannot pause the game.
func _get_nodes_to_remove() -> Array[String]:
	return ["LevelUpScreen"]


func _run_tests() -> void:
	_run = arena.get_node("RunManager")
	_spawner = arena.get_node("Encounters/WaveSpawner")
	_gate = arena.get_node("Encounters/BossGate")
	_remove_camp_enemies()
	# The whole run is played on one health bar. Keep the player alive.
	(player.get_node("Health") as HealthComponent).max_health = 100000.0

	await _test_pathfinding()
	await _test_shrine()
	await _test_waves_open_the_gate()
	await _test_boss_and_victory()


## Camp enemies would wander into the other checks.
func _remove_camp_enemies() -> void:
	for camp_name in ["PathCamp", "CryptCamp"]:
		for child: Node in arena.get_node("Encounters/" + camp_name).get_children():
			if child is EnemyBody:
				child.free()


func _test_pathfinding() -> void:
	section("pathfinding")
	# A straight line between these two points goes through the thicket
	# wall of the south path. The way around is through the side-path opening.
	await place(Vector3(-12.0, 0.2, 40.0))
	var grunt: EnemyBody = await spawn_grunt(Vector3(0.0, 0.2, 30.0))
	grunt.get_ai().alert()
	var waited: int = 0
	while grunt.global_position.distance_to(player.global_position) > 2.5 and waited < 600:
		await physics_frame
		waited += 1
	check("an enemy walks around a wall to reach the player", waited < 600, "took %.1f s" % (waited / 60.0))
	grunt.free()


func _test_shrine() -> void:
	section("side-area shrine")
	var shrine: XpShrine = arena.get_node("Encounters/CryptCamp/XpShrine")
	var experience: Experience = player.get_node("Experience")
	await place(Vector3(-27.0, 0.2, 40.0))
	check("the shrine waits until the player reaches it", not shrine.is_used())
	await place(shrine.global_position + Vector3(1.5, 0.2, 1.5))
	await frames(120)
	check("reaching the shrine gives XP, once", shrine.is_used() and (experience.get_level() > 1 or experience.get_xp() > 0), "level=%d" % experience.get_level())


func _test_waves_open_the_gate() -> void:
	section("arena waves")
	_spawner.rest_time = 0.2
	check("the run starts in the exploring state with an objective", _run.get_state() == RunManager.State.EXPLORING and _run.get_objective() != "")
	await place(Vector3(0.0, 0.2, 2.0))
	await frames(10)
	var first_wave_size: int = _spawner.waves[0].get_enemy_count()
	check("walking into the arena starts the first wave", _run.get_state() == RunManager.State.WAVES and _spawner.get_enemies_alive() == first_wave_size, "alive=%d" % _spawner.get_enemies_alive())
	check("the boss gate is closed during the waves", not _gate.is_open())

	_waves_seen = 1
	_spawner.wave_started.connect(func(_number: int, _count: int) -> void: _waves_seen += 1)
	var waited: int = 0
	while not _spawner.is_cleared() and waited < 1200:
		_kill_wave_enemies()
		await frames(5)
		waited += 5
	check("each wave starts after the one before it is cleared", _waves_seen == _spawner.waves.size(), "waves=%d" % _waves_seen)
	check("clearing the last wave opens the boss gate", _gate.is_open())


func _kill_wave_enemies() -> void:
	for child: Node in _spawner.get_children():
		if child is EnemyBody:
			var health: HealthComponent = (child as EnemyBody).get_health()
			if not health.is_dead():
				health.take_damage(health.max_health)


func _test_boss_and_victory() -> void:
	section("boss and victory")
	var boss_bar: BossHealthBar = arena.get_node("HUD/BossHealthBar")
	var end_screen: RunEndScreen = arena.get_node("RunEndScreen")
	end_screen.show_delay = 0.3
	check("the boss bar is hidden before the fight", not boss_bar.visible)

	await place(Vector3(0.0, 0.2, -42.0))
	await frames(30)
	check("coming near the boss starts the boss fight", _run.get_state() == RunManager.State.BOSS and boss_bar.visible)

	var kills_before: int = _run.get_kills()
	var boss_health: HealthComponent = _run.boss.get_health()
	boss_health.take_damage(boss_health.max_health)
	await frames(5)
	check("killing the boss wins the run", _run.get_state() == RunManager.State.VICTORY and _run.get_kills() == kills_before + 1)
	await frames(60)
	check("the end screen opens and pauses the game", end_screen.is_open() and get_tree().paused)
	get_tree().paused = false
