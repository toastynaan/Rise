extends "res://tests/test_harness.gd"
## Tests the death tiers, slicing and breakable walls.
## Run with: tests/run_all.sh gore


func _run_tests() -> void:
	await _test_slicing()
	await _test_tiers()
	await _test_wall_break()


func _test_slicing() -> void:
	section("Slicing")
	var death: DeathInfo = DeathInfo.new()
	death.position = Vector3(30.0, 0.0, 30.0)
	death.velocity = Vector3(6.0, 2.0, 0.0)
	death.kind = HitInfo.Kind.CUT
	death.cut_height = SliceRules.CUT_AT_WAIST

	var whole: Ragdoll = gore.ragdolls.acquire()
	whole.activate(death, [])
	death.position = Vector3(30.0, 0.0, 36.0)
	var cut: Ragdoll = gore.ragdolls.acquire()
	cut.activate(death, SliceRules.seams_for(death.cut_height, false))
	await frames(45)

	var whole_gap: float = _get_waist_gap(whole)
	var cut_gap: float = _get_waist_gap(cut)
	check("an uncut ragdoll stays in one piece", whole_gap < 0.9, "chest to pelvis %.2f m" % whole_gap)
	check("a waist cut separates the halves", cut_gap > 1.5, "chest to pelvis %.2f m" % cut_gap)

	# Late in a run every ragdoll is a reused one. It must still come apart.
	whole.activate(death, SliceRules.seams_for(death.cut_height, false))
	await frames(45)
	var reused_gap: float = _get_waist_gap(whole)
	check("a reused ragdoll can still be cut", reused_gap > 1.5, "chest to pelvis %.2f m" % reused_gap)
	await frames(580)
	check("ragdolls return to the pool", gore.ragdolls.get_active_count() == 0,
		"active=%d" % gore.ragdolls.get_active_count())


func _test_tiers() -> void:
	section("Death tiers")
	await place(Vector3(0.0, 0.0, 3.0))
	for n in 120:
		horde.spawn(0, Vector3(-4.0 + (n % 12) * 0.7, 0.0, 6.0 + (n / 12) * 0.7))
	await frames(2)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 100.0
	hit.force = 12.0
	horde.damage_circle(Vector3(0.0, 0.0, 9.0), 12.0, hit)
	await frames(5)
	var total: int = gore.full_deaths + gore.cheap_deaths + gore.minimal_deaths
	check("every death is routed to a tier", total == 120, "full=%d cheap=%d minimal=%d" % [
		gore.full_deaths, gore.cheap_deaths, gore.minimal_deaths])
	check("ragdolls stay within the pool", gore.ragdolls.get_active_count() <= gore.ragdolls.pool_size,
		"active=%d" % gore.ragdolls.get_active_count())
	check("the overflow becomes cheap pieces", gore.cheap_deaths > 80 and gore.gibs.get_count() > 80,
		"pieces=%d" % gore.gibs.get_count())
	check("every death leaves blood", gore.splats.get_count() >= 120, "splats=%d" % gore.splats.get_count())
	await frames(620)
	check("pieces clean themselves up", gore.gibs.get_count() == 0, "pieces=%d" % gore.gibs.get_count())


func _test_wall_break() -> void:
	section("Breakable wall")
	var wall: BreakableWall = arena.get_node("BreakableA")
	var gap: Vector3 = wall.global_position
	check("the wall blocks the swarm before it breaks", not horde.nav.is_walkable_at(gap))
	Destruction.blast(get_tree(), gap + Vector3(0.0, 0.0, -3.0), 6.0, 5.0)
	check("a weak blast does not break it", not wall.is_broken())
	Destruction.blast(get_tree(), gap + Vector3(0.0, 0.0, -3.0), 6.0, 20.0)
	check("a strong blast breaks it", wall.is_broken())
	check("the wall becomes flying chunks", WallChunk.live_count == 30, "chunks=%d" % WallChunk.live_count)
	await frames(10)
	check("the swarm can walk through the gap", horde.nav.is_walkable_at(gap))
	await frames(480)
	check("chunks clean themselves up", WallChunk.live_count == 0, "chunks=%d" % WallChunk.live_count)


## Distance between a ragdoll's chest and pelvis.
func _get_waist_gap(ragdoll: Ragdoll) -> float:
	var chest: Node3D = ragdoll.get_node("Part%d" % MannequinSpec.Part.CHEST)
	var pelvis: Node3D = ragdoll.get_node("Part%d" % MannequinSpec.Part.PELVIS)
	return chest.global_position.distance_to(pelvis.global_position)
