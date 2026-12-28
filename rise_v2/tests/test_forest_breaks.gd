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
	await _test_slide_into_boulder()
	await _test_boulder()
	await _test_ruins()
	await _test_rooms()
	await _test_props()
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


## The way a new player will find out: a short slide down the arrival hill.
func _test_slide_into_boulder() -> void:
	section("Sliding into a boulder")
	var boulder: RollingBoulder = null
	for n in range(2, ForestDealer.BOULDERS + 1):
		var other: RollingBoulder = arena.get_node("Boulder%d" % n)
		if other.global_position.z > 80.0 and absf(other.global_position.x) < 30.0:
			boulder = other
	var way: Vector3 = horde.nav.ground.get_normal(boulder.global_position).slide(Vector3.UP).normalized()
	await place(horde.nav.ground.put(boulder.global_position - way * 13.0) + Vector3.UP * 0.1)
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(atan2(-way.x, -way.z), 0.0)
	Input.action_press("move_forward")
	await frames(15)
	player.slide.press()
	var least: float = 99.0
	for n in 90:
		await physics_frame
		if n > 10:
			least = minf(least, player.get_horizontal_speed())
	player.slide.release()
	release_all()
	check("it rolls", boulder == null or not is_instance_valid(boulder) or boulder.is_rolling)
	check("and the slide goes on", least > 6.0, "never under %.1f m/s" % least)
	await frames(60)


func _test_ruins() -> void:
	section("Ruins and great rocks")
	var column: RuinColumn = arena.get_node("Ruin1/Column1")
	var foot: Vector3 = column.global_position
	await place(horde.nav.ground.put(foot + Vector3(12.0, 0.0, 0.0)))
	check("a column is solid", not horde.nav.is_walkable_at(foot))
	horde.spawn(0, horde.nav.ground.put(foot + Vector3(0.0, 0.0, -4.0)))
	horde.agents.speeds[0] = 0.0
	Destruction.blast(get_tree(), foot + Vector3(0.0, 1.0, 1.5), 1.0, 10.0)
	check("a blast that fells trees leaves it standing", not column.is_broken())
	Destruction.blast(get_tree(), foot + Vector3(0.0, 1.0, 1.5), 1.0, 14.0)
	await frames(100)
	check("a harder one throws it onto who stands behind it", column.is_broken() and horde.get_count() == 0, "%d left" % horde.get_count())
	check("its place is free", horde.nav.is_walkable_at(foot))
	var number: int = 1
	# The boulder may have broken some.
	while arena.get_node("GreatRock%d" % number).is_broken():
		number += 1
	var rock: BreakableRock = arena.get_node("GreatRock%d" % number)
	await place(horde.nav.ground.put(rock.global_position + Vector3(0.0, 0.0, 6.0)))
	Destruction.blast(get_tree(), rock.global_position + Vector3(0.0, 1.0, 2.6), 1.0, 20.0)
	check("a great rock needs more than ruins do", not rock.is_broken())
	Destruction.blast(get_tree(), rock.global_position + Vector3(0.0, 1.0, 2.6), 1.0, 24.0)
	check("and breaks at 24", rock.is_broken())
	check("rubble stays", arena.get_node("Remains").rubble_count > 10, "%d pieces" % arena.get_node("Remains").rubble_count)


func _test_rooms() -> void:
	section("The rock rooms")
	for n in range(1, 5):
		var wall: WeakWall = arena.get_node("WeakWall%d" % n)
		check("the back of room %d is shut" % n, not horde.nav.is_walkable_at(wall.global_position))
	var wall: WeakWall = arena.get_node("WeakWall1")
	var behind: Vector3 = wall.global_position - wall.global_basis.z * 3.0
	Destruction.blast(get_tree(), behind + Vector3(0.0, 1.0, 0.0), 3.0, 14.0)
	check("from outside it holds against ruins' force", not wall.is_broken())
	await place(horde.nav.ground.put(wall.global_position + wall.global_basis.z * 4.0))
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(wall.global_rotation.y, 0.0)
	Input.action_press("move_forward")
	await frames(70)
	release_all()
	check("from inside the player runs right through", wall.is_broken() and wall.to_local(player.global_position).z < 0.0, "%.1f m past it" % -wall.to_local(player.global_position).z)
	await frames(10)
	check("and the swarm can use it", horde.nav.is_walkable_at(wall.global_position))
	var rocks: ForestRocks = arena.get_node("Rocks")
	var place_of: Vector3 = horde.nav.ground.put(rocks.places[0])
	check("the rock around it stands at 30", not rocks.try_break(place_of, 1.0, 30.0))
	check("and breaks at 40", rocks.try_break(place_of, 1.0, 40.0))


func _test_props() -> void:
	section("Fences and the like")
	var props: ForestProps = arena.get_node("Props")
	var index: int = 0
	while horde.nav.is_walkable_at(props.places[index]) == false:
		index += 1
	var foot: Vector3 = horde.nav.ground.put(props.places[index])
	var before: int = props.broken_count
	await place(foot + Vector3(0.0, 0.2, 0.0))
	await frames(5)
	check("they break at a touch", props.broken_count > before, "%d broken" % (props.broken_count - before))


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
