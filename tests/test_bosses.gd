extends "res://tests/test_harness.gd"
## The bosses of floors 1 to 3: each wakes, uses every one of its moves without
## an error, changes at half health and comes apart when it dies.
##
## test_bosses_deep.gd does the same for floors 4 to 6, and test_boss_rules.gd
## tests what they all share, so that the three can run side by side.

const _FOLDER: String = "res://scenes/enemies/%s.tscn"
const _BOSSES: Array[String] = ["seal_warden", "throne_king", "vein_eater", "bell_saint", "ashen_wyrm", "first_risen"]


func _get_floors() -> Array:
	return [0, 1, 2]


func _run_tests() -> void:
	for floor_index: int in _get_floors():
		Ascent.depth = floor_index + 1
		await _fight(_BOSSES[floor_index])
	Ascent.depth = 1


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
