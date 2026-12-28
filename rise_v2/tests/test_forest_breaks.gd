extends "res://tests/test_harness.gd"
## Tests for what breaks in the forest: boulders that roll, trees that push
## each other over, and what is left on the ground.
## Run with: tests/run_all.sh forest_breaks
##
## With the extra argument "rolls" it rolls every boulder down its hill and
## prints how far each one gets.

const LEVEL: String = "res://scenes/floors/forest.tscn"

var _crushed: int = 0


func _get_scene_path() -> String:
	ForestDeal.next_seed = 1
	return LEVEL


func _run_tests() -> void:
	arena.get_node("Run/Pacing").set_physics_process(false)
	arena.get_node("Run/Parties").set_physics_process(false)
	await frames(100)
	spawner.target_count = 0
	silence_abilities()
	await _test_boulder()
	if "rolls" in OS.get_cmdline_user_args():
		await _show_rolls()


func _test_boulder() -> void:
	section("A rolling boulder")
	var boulder: RollingBoulder = arena.get_node("Boulder1")
	var foot: Vector3 = boulder.global_position
	health.invulnerable = false
	var before: float = health.get_current_health()
	check("at rest it is solid", not horde.nav.is_walkable_at(foot))
	Destruction.blast(get_tree(), foot + Vector3(0.0, 1.0, 2.2), 1.0, 8.0)
	check("a weak blow does not move it", not boulder.is_rolling)
	# The player stands right in its way, and a crowd behind them.
	await place(foot + Vector3(-1.0, 0.0, -6.0))
	for n in 24:
		horde.spawn(0, horde.nav.ground.put(foot + Vector3(-4.0 + (n % 6) * 1.2, 0.0, -14.0 - floorf(n / 6.0) * 1.2)))
	await frames(2)
	for n in horde.get_count():
		horde.agents.speeds[n] = 0.0
	boulder.stopped.connect(func(count: int) -> void: _crushed = count)
	Destruction.blast(get_tree(), foot + Vector3(0.3, 1.0, 2.2), 1.0, 14.0)
	check("a strong one sets it rolling", boulder.is_rolling)
	await frames(100)
	check("it flattens the crowd below", horde.get_count() <= 12, "%d of 24 left" % horde.get_count())
	check("it does not hurt the player", health.get_current_health() >= before, "%.0f of %.0f" % [health.get_current_health(), before])
	check("its place is free now", horde.nav.is_walkable_at(foot))
	health.invulnerable = true
	for n in 20:
		if _crushed == 0:
			await frames(60)
	check("it comes to an end", _crushed > 0, "%d crushed" % _crushed)
	await clear_horde()


func _show_rolls() -> void:
	section("Where the others go")
	var rolling: Dictionary = {}
	for n in range(2, ForestDealer.BOULDERS + 1):
		var boulder: RollingBoulder = arena.get_node("Boulder%d" % n)
		var down: Vector3 = horde.nav.ground.get_normal(boulder.global_position).slide(Vector3.UP).normalized()
		rolling[boulder] = {"from": boulder.global_position, "to": boulder.global_position, "ticks": 0, "fastest": 0.0, "length": 0.0}
		Destruction.blast(get_tree(), boulder.global_position + Vector3.UP * 1.7 - down * 2.0, 1.0, 14.0)
	for tick in 1100:
		await get_tree().physics_frame
		for boulder: Variant in rolling:
			if not is_instance_valid(boulder) or not boulder.is_physics_processing():
				continue
			var roll: Dictionary = rolling[boulder]
			var step: float = boulder.global_position.distance_to(roll["to"])
			roll["fastest"] = maxf(roll["fastest"], step * 60.0)
			roll["length"] += step
			roll["to"] = boulder.global_position
			roll["ticks"] += 1
	for boulder: Variant in rolling:
		var roll: Dictionary = rolling[boulder]
		info("%s to %s: %.0f m in %.1f s, up to %.0f m/s" % [roll["from"].round(), roll["to"].round(), roll["length"], roll["ticks"] / 60.0, roll["fastest"]])
	info("trees felled: %d, logs: %d" % [arena.get_node("Trees").fallen, arena.get_node("Remains").log_count])
