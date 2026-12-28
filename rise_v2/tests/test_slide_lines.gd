extends "res://tests/test_harness.gd"
## Rides every slide line of the forest and checks that none of them stops
## the player: no wall, no tree, and never slower than a run on the way.
## Run with: tests/run_all.sh slide_lines
##
## With "speeds" as an extra argument it prints how fast each line is.

const LEVEL: String = "res://scenes/floors/forest.tscn"
const Lines: GDScript = preload("res://tools/forest_lines.gd")
## The rider looks this far ahead along the line, in places of half a meter.
const LOOK_AHEAD: int = 14
const LONGEST_RIDE: int = 900
## Slower than this on the way is a stop.
const LEAST_SPEED: float = 6.5

var ground: GroundHeights


func _get_scene_path() -> String:
	ForestDeal.next_seed = 1
	return LEVEL


func _run_tests() -> void:
	ground = arena.get_node("Horde/NavGrid").ground
	await frames(100)
	arena.get_node("Run/Pacing").set_physics_process(false)
	arena.get_node("Run/Parties").set_physics_process(false)
	spawner.target_count = 0
	silence_abilities()
	await clear_horde()
	section("Slide lines")
	for line: Dictionary in Lines.LINES:
		await _ride(line)


func _ride(line: Dictionary) -> void:
	var track: PackedVector3Array = Lines.get_track(line)
	var lips: Array[Vector3] = Lines.get_lips(line)
	var way: Vector3 = (track[4] - track[0]).slide(Vector3.UP).normalized()
	player.slide.release()
	player.slide.cancel()
	_look_along(way)
	await place(ground.put(track[0] - way * 5.0) + Vector3.UP * 0.1)
	await frames(10)
	Input.action_press("move_forward")
	await frames(25)
	player.slide.press()
	var at: int = 0
	var top: float = 0.0
	var least: float = 99.0
	var least_at: Vector3 = Vector3.ZERO
	var walls: int = 0
	var speeds: String = ""
	var next_note: int = 0
	for n in LONGEST_RIDE:
		at = _find_place(track, at)
		if at >= track.size() - 4:
			break
		_look_along((track[mini(at + LOOK_AHEAD, track.size() - 1)] - player.global_position).slide(Vector3.UP).normalized())
		for lip in lips:
			if player.is_on_floor() and (lip - player.global_position).slide(Vector3.UP).length() < 1.1:
				player.get_node("Jump").request()
		await physics_frame
		var speed: float = player.get_horizontal_speed()
		top = maxf(top, speed)
		if speed < least and at > 6:
			least = speed
			least_at = player.global_position
		if player.is_on_wall():
			walls += 1
		if at >= next_note:
			speeds += " %.0f" % speed
			next_note = at + 10
	player.slide.release()
	release_all()
	if "speeds" in OS.get_cmdline_user_args():
		info("%s: %s" % [line["name"], speeds])
	check("%s is ridden to its end" % line["name"], at >= track.size() - 4, "%d of %d m" % [at / 2, track.size() / 2])
	check("  and never stops the player", least > LEAST_SPEED and walls < 3, "%.1f to %.1f m/s, slowest at %.0v, %d ticks at a wall" % [least, top, least_at, walls])


## The place on the line next to the player, never going back.
func _find_place(track: PackedVector3Array, from: int) -> int:
	var best: int = from
	var least: float = INF
	for n in range(from, mini(from + 50, track.size())):
		var gap: float = (track[n] - player.global_position).slide(Vector3.UP).length()
		if gap < least:
			least = gap
			best = n
	return best


func _look_along(way: Vector3) -> void:
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(atan2(-way.x, -way.z), -0.4)
