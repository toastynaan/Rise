extends "res://tests/test_harness.gd"
## Camera rig checks: follow, pitch limits and collision.
## Positions below match the test stations in scenes/arenas/graybox_arena.tscn.
##
## Mouse look itself cannot be tested here. Headless mode cannot capture the mouse.

const OPEN_FLOOR: Vector3 = Vector3(0.0, 0.2, 14.0)
const CORRIDOR_DEAD_END: Vector3 = Vector3(-22.5, 0.2, 0.0)


func _run_tests() -> void:
	await _test_follow()
	await _test_pitch_limits()
	await _test_wall_collision()
	await _test_corridor_collision()


func _test_follow() -> void:
	section("follow")
	await place(OPEN_FLOOR)
	var expected: Vector3 = player.global_position + rig.target_offset
	check("pivot is top-level and sits on the player", rig.top_level and rig.global_position.distance_to(expected) < 0.05)
	check("open space: spring arm at full length", absf(arm.get_hit_length() - arm.spring_length) < 0.05, "hit_length=%.2f" % arm.get_hit_length())

	await hold("move_forward", 1.0)
	var lag: float = rig.global_position.distance_to(player.global_position + rig.target_offset)
	check("pivot keeps up while walking", lag < 0.5, "lag=%.2f m" % lag)


func _test_pitch_limits() -> void:
	section("pitch limits")
	look(0.0, -200.0)
	check("pitch clamps at the minimum", absf(rad_to_deg(rig.get_pitch()) - rig.min_pitch_degrees) < 0.01)
	look(0.0, 200.0)
	check("pitch clamps at the maximum", absf(rad_to_deg(rig.get_pitch()) - rig.max_pitch_degrees) < 0.01)

	await place(OPEN_FLOOR)
	look(0.0, rig.max_pitch_degrees)
	await frames(10)
	check("lowest camera angle stays above the floor", camera.global_position.y > 0.2, "y=%.2f" % camera.global_position.y)


func _test_wall_collision() -> void:
	section("wall collision")
	# Back against the south wall (face at z = 24). The camera would be behind it.
	await place(Vector3(0.0, 0.2, 22.5))
	await frames(10)
	check("back to a wall: arm shortens and camera stays inside", arm.get_hit_length() < 2.0 and camera.global_position.z < 24.0, "hit_length=%.2f" % arm.get_hit_length())


func _test_corridor_collision() -> void:
	section("corridor collision")
	# The corridor is 3 m wide (z from -1.5 to 1.5) with a roof at y = 3.5.
	await place(CORRIDOR_DEAD_END, -90.0)
	await frames(10)
	check("looking out of the dead end: camera stays in the corridor", _is_camera_in_corridor(), str(camera.global_position))

	look(0.0, DEFAULT_PITCH_DEGREES)
	await frames(10)
	check("looking sideways: camera does not pass the side wall", _is_camera_in_corridor(), str(camera.global_position))

	look(0.0, rig.min_pitch_degrees)
	await frames(10)
	check("camera high: stays under the roof", _is_camera_in_corridor(), str(camera.global_position))


func _is_camera_in_corridor() -> bool:
	var position: Vector3 = camera.global_position
	return position.x > -24.0 and absf(position.z) < 1.5 and position.y < 3.5
