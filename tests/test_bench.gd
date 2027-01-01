extends "res://tests/test_harness.gd"
## The benchmark. Not a test: it opens a window, fills the arena with
## enemies, gives the player a mid-run build and a full army of 50
## summons, and reports the frame rate.
##
## Run with: tests/run_bench.sh [enemy count] [fullscreen] [folder] [forest]
## "floor3" in place of "forest" does the same on floor 3.
## With "breaking" in place of "forest" a boulder rolls through the crowd and
## trees fall next to the player all the time.
##
## The player runs in a wide circle with god mode on and slams every few
## seconds, so every system is busy: steering, climbing, all three death
## tiers, blood, wall breaks and the army.

const WARM_UP_SECONDS: float = 8.0
const MEASURE_SECONDS: float = 15.0
const SLAM_EVERY_SECONDS: float = 5.5
## Camera turn speed in radians per second. Sets the size of the circle.
const TURN_SPEED: float = 0.45
## A frame longer than this is reported as a hitch.
const HITCH_SECONDS: float = 0.03
## The army is kept at this size: warriors, archers, colossi. The passing
## dead fill it up to the most the army can hold.
const ARMY: Array[int] = [25, 8, 3]

var _measuring: bool = false
var _frame_times: PackedFloat32Array = PackedFloat32Array()
var _step_total: float = 0.0
var _army_step_total: float = 0.0
## Frames in which the window was behind another one and was drawn by hand.
var _hidden_frames: int = 0
var _gpu_total: float = 0.0
var _turning: bool = false
var _screenshot_folder: String = ""


func _get_scene_path() -> String:
	if "forest" in OS.get_cmdline_user_args() or "breaking" in OS.get_cmdline_user_args():
		return "res://scenes/floors/forest.tscn"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("floor"):
			Ascent.depth = int(argument.trim_prefix("floor"))
			WorldFloor.next_seed = 7
			return Ascent.FLOORS[Ascent.depth - 1]
	return ARENA_SCENE


func _process(delta: float) -> void:
	if _turning:
		var rig: CameraRig = player.get_node("CameraPivot")
		rig.set_look_angles(rig.get_yaw() + TURN_SPEED * delta, rig.get_pitch())
	if not DisplayServer.window_can_draw():
		# macOS does not draw a window that nobody sees. So draw it here.
		RenderingServer.force_draw(false)
		_hidden_frames += int(_measuring)
	if _measuring:
		_frame_times.append(delta)
		_gpu_total += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		_step_total += horde.step_msec
		_army_step_total += army.step_msec
		if delta > HITCH_SECONDS:
			info("hitch %.0f ms at %.1f s  (ragdolls %d, chunks %d, splats %d)" % [
				delta * 1000.0, _frame_times.size() / 120.0, gore.ragdolls.get_active_count(),
				WallChunk.live_count, gore.splats.get_count()])


func _run_tests() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var enemy_count: int = 500
	if arguments.size() > 1:
		enemy_count = int(arguments[1])
	var fullscreen: bool = arguments.size() > 2 and arguments[2] == "fullscreen"
	if arguments.size() > 3:
		_screenshot_folder = arguments[3]
	if fullscreen:
		get_window().mode = Window.MODE_FULLSCREEN
	else:
		get_window().mode = Window.MODE_WINDOWED
		# It disturbs nobody: it takes no keys and may stay behind. See _process().
		get_window().set_flag(Window.FLAG_NO_FOCUS, true)
		for attempt in 30:
			await get_tree().process_frame
			get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

	section("Benchmark: %d enemies" % enemy_count)
	if arena.has_node("Run"):
		await get_tree().create_timer(2.0).timeout
		arena.get_node("Run/Pacing").set_physics_process(false)
	spawner.spawn_rate = 200.0
	spawner.target_count = enemy_count
	for argument in arguments:
		if argument.begins_with("cast="):
			_use_cast(int(argument.trim_prefix("cast=")))
	# A build from late in the first floor.
	for id: StringName in [&"severing_slash", &"psychic_bolt", &"blade_orbit", &"telekinetic_grasp", &"gravity_well"]:
		give(id)
		upgrade(id, 10)
	_turning = true
	Input.action_press("move_forward")
	_slam_on_a_timer()
	_keep_army_full()
	if "breaking" in arguments:
		_break_the_forest()

	# Screenshots stall a frame, so they are taken outside the measured time.
	await get_tree().create_timer(WARM_UP_SECONDS - 1.0).timeout
	_save_screenshot("bench_before")
	await get_tree().create_timer(1.0).timeout
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_measuring = true
	await get_tree().create_timer(MEASURE_SECONDS).timeout
	_measuring = false
	_save_screenshot("bench_after")
	_report(enemy_count)


func _slam_on_a_timer() -> void:
	player.skills.equip(SkillSlots.Slot.PRIMARY, player.ability_pool.find(&"kinetic_slam"))
	while true:
		await get_tree().create_timer(SLAM_EVERY_SECONDS).timeout
		player.skills.press(SkillSlots.Slot.PRIMARY)


## Always one boulder on its way, and four trees falling each second.
func _break_the_forest() -> void:
	var trees: ForestTrees = ForestTrees.find(self)
	var rolled: int = 0
	while true:
		if rolled % 3 == 0:
			var boulder: RollingBoulder = RollingBoulder.new()
			var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * 14.0
			boulder.position = horde.nav.ground.put(player.global_position + side)
			arena.add_child(boulder)
			boulder.try_break(boulder.global_position + side.normalized() + Vector3.UP * 1.7, 2.0, 18.0)
		rolled += 1
		var near: PackedInt32Array = trees.get_near(player.global_position, 26.0)
		for n in mini(4, near.size()):
			trees.fell(near[n], Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU))
		if _measuring and rolled % 5 == 0:
			info("felled %d trees, %d falling" % [trees.fallen, trees.falling])
		await get_tree().create_timer(1.0).timeout


func _keep_army_full() -> void:
	while true:
		for unit in ARMY.size():
			for n in ARMY[unit] - army.count_of(unit):
				army.raise(unit, player.global_position + Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-4.0, 4.0)))
		for n in ArmySim.MAX_BODIES - army.get_count():
			army.raise_passing(player.global_position + Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-6.0, 6.0)), 6.0, &"raise_dead")
		await get_tree().create_timer(1.0).timeout


func _report(enemy_count: int) -> void:
	var frames_seen: int = _frame_times.size()
	info("%d frames, %d of them drawn by hand because the window was hidden" % [frames_seen, _hidden_frames])
	info("graphics time average %.1f ms" % (_gpu_total / frames_seen))
	var total: float = 0.0
	for frame_time in _frame_times:
		total += frame_time
	var sorted_times: PackedFloat32Array = _frame_times.duplicate()
	sorted_times.sort()
	var slow_frame: float = sorted_times[int(frames_seen * 0.99)]
	var size: Vector2i = get_window().size

	info("window %d x %d" % [size.x, size.y])
	info("enemies alive %d of %d" % [horde.get_count(), enemy_count])
	info("average %.0f fps" % (frames_seen / total))
	info("slowest 1%% of frames %.0f fps (%.1f ms)" % [1.0 / slow_frame, slow_frame * 1000.0])
	info("worst frame %.1f ms" % (sorted_times[frames_seen - 1] * 1000.0))
	info("%d draw calls, %.1f million triangles" % [
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000000.0])
	info("horde step average %.2f ms" % (_step_total / frames_seen))
	info("army of %d, step average %.2f ms" % [army.get_count(), _army_step_total / frames_seen])
	info("deaths full %d, cheap %d, minimal %d" % [gore.full_deaths, gore.cheap_deaths, gore.minimal_deaths])
	info("splats %d, live ragdolls %d, pieces %d" % [
		gore.splats.get_count(), gore.ragdolls.get_active_count(), gore.gibs.get_count()])
	check("average frame rate is 60 fps or better", frames_seen / total >= 60.0)
	check("horde step is within 4 ms", _step_total / frames_seen <= 4.0)


func _save_screenshot(file_name: String) -> void:
	if _screenshot_folder == "":
		return
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(_screenshot_folder.path_join(file_name + ".png"))


## The mixed crowd of one floor, as it is late in the raid.
func _use_cast(depth: int) -> void:
	Ascent.depth = depth
	spawner.mix.resize(horde.enemy_types.size())
	FloorCast.current().fill_mix(spawner.mix, 600.0, 600.0)
