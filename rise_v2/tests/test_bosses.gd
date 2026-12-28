extends "res://tests/test_harness.gd"
## The six bosses: each wakes, uses every one of its moves without an error,
## changes at half health and comes apart when it dies.

const _FOLDER: String = "res://scenes/enemies/%s.tscn"
const _BOSSES: Array[String] = ["seal_warden", "throne_king", "vein_eater", "bell_saint", "ashen_wyrm", "first_risen"]


func _run_tests() -> void:
	for floor_index in _BOSSES.size():
		Ascent.depth = floor_index + 1
		await _fight(_BOSSES[floor_index])
	Ascent.depth = 1
	await _test_pit()
	await _test_slow_leap()


func _fight(file: String) -> void:
	section(file)
	await clear_horde()
	await place(Vector3(0.0, 0.1, 12.0))
	var boss: BigEnemy = (load(_FOLDER % file) as PackedScene).instantiate() as BigEnemy
	arena.add_child(boss)
	boss.global_position = Vector3(0.0, 0.1, 0.0)
	await frames(40)
	var brain: BossBrain = boss.get_node("AI") as BossBrain
	check("it wakes when the player is near", brain._is_awake)
	await _hold(90)
	await _use_all(brain, boss)
	boss.health.set_ratio(0.45)
	for n in 60:
		await _hold(20)
		if brain.is_second and brain._walks:
			break
	check("it changes at half health", brain.is_second)
	await _use_all(brain, boss)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 1000000.0
	boss.take_hit(hit, Vector3.FORWARD)
	await frames(5)
	var fall: BossFall = _find_fall()
	check("it falls", fall != null)
	await frames(520)
	check("and nothing of it is left", not is_instance_valid(fall))


## A strip of the floor is a pit now. A charge has to end before it.
func _test_pit() -> void:
	section("Pits")
	await clear_horde()
	var nav: NavGrid = horde.nav
	var was: PackedByteArray = nav.water.duplicate()
	for cell in nav.water.size():
		var spot: Vector3 = nav.get_cell_center(cell)
		if spot.z > 7.0 and spot.z < 11.0:
			nav.water[cell] = 1
	var boss: BigEnemy = await _place_boss("seal_warden", Vector3(0.0, 0.1, 16.0))
	var attacks: BossAttacks = (boss.get_node("AI") as BossBrain).attacks
	boss.get_node("AI").set("_walks", false)
	attacks.charge(24.0, 20.0, 3.0, 1.0, 0.3)
	var furthest: float = 0.0
	for n in 120:
		await _hold(1)
		furthest = maxf(furthest, boss.global_position.z)
	check("a charge ends before a pit", furthest > 2.0 and furthest < 7.0, "went %.1f m of 7" % furthest)
	nav.water = was
	boss.queue_free()
	await frames(5)


## Slowed time slows the jump and its clock alike, so it still lands on the mark.
func _test_slow_leap() -> void:
	section("A leap in slowed time")
	var boss: BigEnemy = await _place_boss("throne_king", Vector3(0.0, 0.1, 16.0))
	var brain: BossBrain = boss.get_node("AI") as BossBrain
	brain.set("_walks", false)
	EnemyAttacks.tempo = 0.42
	await brain.attacks.leap(Vector3(0.0, 0.1, 10.0), 3.0, 1.0, 1.0)
	EnemyAttacks.tempo = 1.0
	check("it lands on its mark", absf(boss.global_position.z - 10.0) < 1.0, "%.1f m, wanted 10" % boss.global_position.z)
	boss.queue_free()
	await frames(5)


## Awake, but its own fight has not begun: it does only what a test asks for.
func _place_boss(file: String, at: Vector3) -> BigEnemy:
	await place(at)
	var boss: BigEnemy = (load(_FOLDER % file) as PackedScene).instantiate() as BigEnemy
	arena.add_child(boss)
	boss.global_position = Vector3(0.0, 0.1, 0.0)
	boss.get_node("AI").set("_is_awake", true)
	await frames(5)
	return boss


## Stops its own choosing, and lets it do each move once.
func _use_all(brain: BossBrain, boss: BigEnemy) -> void:
	while not brain._walks:
		await _hold(5)
	var hits: Array[float] = []
	health.invulnerable = false
	health.damaged.connect(func(amount: float) -> void: hits.append(amount))
	for move in brain._moves:
		if move.half == 2 and not brain.is_second or move.half == 1 and brain.is_second:
			continue
		brain._last = null
		brain._choose_only = move
		await place(boss.global_position + brain.facing() * clampf(5.5, move.nearest, move.furthest))
		var label: String = move.action.get_method()
		var before: int = hits.size()
		var ticks: int = 0
		while brain._last != move and ticks < 400:
			await _hold(1)
			ticks += 1
		while not brain._walks and ticks < 1500:
			await _hold(1)
			ticks += 1
			health.heal(1000.0)
		check(label, brain._walks and ticks < 1500, "%.1f s, %d hits on one who stands still" % [ticks / 60.0, hits.size() - before])
		await _hold(30)
	brain._choose_only = null
	health.invulnerable = true


## Keeps the player where they are, whatever pushes them.
func _hold(ticks: int) -> void:
	for n in ticks:
		await physics_frame


func _find_fall() -> BossFall:
	for child in arena.get_children():
		if child is BossFall:
			return child
	return null
