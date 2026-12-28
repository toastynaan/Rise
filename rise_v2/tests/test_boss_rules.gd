extends "res://tests/test_harness.gd"
## What every boss keeps to: no pits, no walls, marks that can be seen, and an
## end that ends its attacks too.

const _FOLDER: String = "res://scenes/enemies/%s.tscn"


func _run_tests() -> void:
	await _test_pit()
	await _test_slow_leap()
	await _test_blink()
	await _test_death()
	_test_arc_mark()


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


## The player stands at a wall. The boss may not end up in it or behind it.
func _test_blink() -> void:
	section("A blink next to a wall")
	var boss: BigEnemy = await _place_boss("bell_saint", Vector3(0.0, 0.1, 16.0))
	var attacks: BossAttacks = (boss.get_node("AI") as BossBrain).attacks
	boss.get_node("AI").set("_walks", false)
	var bad: int = 0
	var moved: int = 0
	for spot: Vector3 in [Vector3(0.0, 0.1, 16.0), Vector3(-12.0, 0.1, 14.0), Vector3(14.0, 0.1, -12.0), Vector3(0.0, 0.1, -16.0)]:
		await place(spot)
		for n in 6:
			var before: Vector3 = boss.global_position
			attacks.blink(spot + Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 6.0) * 9.0)
			if boss.global_position.distance_to(before) > 0.1:
				moved += 1
				bad += int(not attacks.has_room(boss.global_position))
	check("it always has room and sees the player", bad == 0 and moved > 12, "%d moves, %d bad" % [moved, bad])
	boss.queue_free()
	await frames(5)


## The end of a boss ends its attacks, and takes the swarm around it along.
func _test_death() -> void:
	section("The end of a boss")
	await clear_horde()
	var boss: BigEnemy = await _place_boss("seal_warden", Vector3(0.0, 0.1, 16.0))
	var attacks: BossAttacks = (boss.get_node("AI") as BossBrain).attacks
	for n in 10:
		horde.spawn(0, Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 10.0) * 7.0)
	attacks.burst(player.global_position, 3.0, 2.0, 50.0, &"root")
	attacks.ring(boss.global_position, 26.0, 3.0, 50.0)
	health.invulnerable = false
	health.heal(1000.0)
	var hits: Array[float] = []
	var note: Callable = func(amount: float) -> void: hits.append(amount)
	health.damaged.connect(note)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 10000000.0
	boss.take_hit(hit, Vector3.FORWARD)
	await frames(200)
	check("nothing it sent still hits", hits.is_empty(), str(hits))
	check("the swarm around it is thrown down", horde.get_count() == 0, "%d left" % horde.get_count())
	health.damaged.disconnect(note)
	health.invulnerable = true


## A slice of the ground that faces down is there, but nobody sees it.
func _test_arc_mark() -> void:
	section("The mark of a swing")
	var mark: Telegraph = Telegraph.arc(arena, Vector3.ZERO, Vector3.FORWARD, 6.0, 1.0, 1.0)
	var points: PackedVector3Array = (mark.get_child(0) as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# Godot shows the side from which the corners go around clockwise.
	var way: Vector3 = (points[2] - points[0]).cross(points[1] - points[0])
	check("it can be seen from above", way.y > 0.0)
	mark.queue_free()


## Awake, but its own fight has not begun: it does only what a test asks for.
func _place_boss(file: String, at: Vector3) -> BigEnemy:
	await place(at)
	var boss: BigEnemy = (load(_FOLDER % file) as PackedScene).instantiate() as BigEnemy
	arena.add_child(boss)
	boss.global_position = Vector3(0.0, 0.1, 0.0)
	boss.get_node("AI").set("_is_awake", true)
	await frames(5)
	return boss



## Keeps the player where they are, whatever pushes them.
func _hold(ticks: int) -> void:
	for n in ticks:
		await physics_frame
