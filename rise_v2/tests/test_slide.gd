extends "res://tests/test_harness.gd"
## Tests for slopes and sliding, on the long hill the forest starts on.
## Run with: tests/run_all.sh slide

const LEVEL: String = "res://scenes/floors/forest.tscn"
const TOP: Vector3 = Vector3(-1.0, 0.0, 88.0)
## Where the player arrives. From here it is level toward +Z.
const LEVEL_GROUND: Vector3 = Vector3(0.0, 0.0, 98.0)

var ground: GroundHeights


func _get_scene_path() -> String:
	return LEVEL


func _run_tests() -> void:
	ground = arena.get_node("Horde/NavGrid").ground
	await frames(100)
	arena.get_node("Run/Pacing").set_physics_process(false)
	arena.get_node("Run/Parties").set_physics_process(false)
	spawner.target_count = 0
	silence_abilities()
	await clear_horde()
	await _test_feet()
	await _test_downhill()
	await _test_flat()
	await _test_chain()
	await _test_crash()
	await _test_swarm()


func _test_feet() -> void:
	section("Walking on slopes")
	await _stand(TOP)
	Input.action_press("move_forward")
	var in_air: int = 0
	for n in 200:
		await physics_frame
		if not player.is_on_floor():
			in_air += 1
	check("running downhill keeps the feet on the ground", in_air < 4, "%d of 200 ticks in the air" % in_air)
	check("and never goes over running speed", player.get_horizontal_speed() < player.get_node("Walk").run_speed + 0.2, "%.1f m/s" % player.get_horizontal_speed())
	release_all()


func _test_downhill() -> void:
	section("Sliding down")
	await _stand(TOP)
	Input.action_press("move_forward")
	await frames(20)
	player.slide.press()
	var top_speed: float = 0.0
	var dropped: float = player.global_position.y
	var in_air: int = 0
	var blips: int = 0
	for n in 240:
		await physics_frame
		top_speed = maxf(top_speed, player.slide.get_speed())
		if not player.is_on_floor():
			in_air += 1
			continue
		# A real jump over a rise takes longer.
		if in_air > 0 and in_air < 10:
			blips += 1
		in_air = 0
	check("a slide keeps its hold on rough ground", blips < 3, "lost it %d times" % blips)
	check("a long slope more than doubles the speed", top_speed > player.get_node("Walk").run_speed * 2.0, "%.1f m/s after %.1f m down" % [top_speed, dropped - player.global_position.y])
	var seconds: float = await _get_seconds_to_normal()
	check("the speed is gone again a few seconds later", seconds < 8.0, "%.1f s" % seconds)
	player.slide.release()
	release_all()


func _test_flat() -> void:
	section("Sliding on the flat")
	await _stand(LEVEL_GROUND)
	Input.action_press("move_back")
	await frames(20)
	player.slide.press()
	await frames(6)
	var first: float = player.slide.get_speed()
	await frames(70)
	check("it only slows down", player.slide.get_speed() < first - 2.0, "%.1f to %.1f m/s" % [first, player.slide.get_speed()])
	player.slide.release()
	release_all()


func _test_chain() -> void:
	section("Chained slides")
	var on_foot: float = await _run_out(false)
	var chained: float = await _run_out(true)
	check("letting go brings the player back to running", on_foot < player.get_node("Walk").run_speed + 0.3, "%.1f m/s after 1.5 s" % on_foot)
	check("jumping keeps the speed", chained > on_foot + 4.0, "%.1f m/s after 1.5 s" % chained)


## Slides down the hill, then lets go. With `jumps` it hops on instead of
## running. The speed after 1.5 seconds.
func _run_out(jumps: bool) -> float:
	await _stand(TOP)
	Input.action_press("move_forward")
	await frames(20)
	player.slide.press()
	await frames(110)
	if not jumps:
		player.slide.release()
	for n in 90:
		if jumps and player.is_on_floor():
			player.get_node("Jump").request()
		await physics_frame
	var speed: float = player.get_horizontal_speed()
	player.slide.release()
	release_all()
	await frames(5)
	return speed


func _test_crash() -> void:
	section("Crashing")
	var trees: ForestTrees = arena.get_node("Trees")
	var before: int = trees.fallen
	var foot: Vector3 = trees.get_foot(_find_free_tree(trees))
	await _stand(foot + Vector3(0.0, 0.0, 4.0))
	_slide_at(Vector3(0.0, 0.0, -18.0))
	await frames(30)
	check("a fast slide goes through a tree", trees.fallen > before and player.global_position.z < foot.z, "%.1f m past it" % (foot.z - player.global_position.z))
	player.slide.release()


## A tree on nearly level, open ground.
func _find_free_tree(trees: ForestTrees) -> int:
	for index in trees.get_near(Vector3(20.0, 0.0, 70.0), 60.0):
		var foot: Vector3 = trees.get_foot(index)
		var start: Vector3 = foot + Vector3(0.0, 0.0, 5.0)
		var is_level: bool = absf(horde.nav.height_at(start) - horde.nav.height_at(foot + Vector3(0.0, 0.0, -4.0))) < 1.0
		if is_level and horde.nav.has_clear_line(start, foot + Vector3(0.0, 0.0, 2.0)):
			return index
	return 0


func _test_swarm() -> void:
	section("Through the swarm")
	await _stand(LEVEL_GROUND)
	for n in 6:
		horde.spawn(0, player.global_position + Vector3(0.4 * (n % 3 - 1), 0.0, 4.0 + n))
	await frames(3)
	_slide_at(Vector3(0.0, 0.0, 16.0))
	await frames(45)
	check("a fast slide goes through small enemies", player.slide.get_speed() > 9.0, "%.1f m/s left" % player.slide.get_speed())
	player.slide.release()
	await clear_horde()


func _stand(at: Vector3) -> void:
	player.slide.release()
	player.slide.cancel()
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(0.0, -0.4)
	await place(ground.put(at) + Vector3.UP * 0.1)
	await frames(15)


## Starts a slide at a given speed.
func _slide_at(speed: Vector3) -> void:
	player.slide.press()
	player.slide.carry(speed)


func _get_seconds_to_normal() -> float:
	for n in 600:
		if player.get_horizontal_speed() <= player.get_node("Walk").run_speed + 0.1:
			return n / 60.0
		await physics_frame
	return 10.0
