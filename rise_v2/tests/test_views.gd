extends "res://tests/test_harness.gd"
## Takes one picture from each of a few fixed places in the forest, so that
## its look can be compared before and after a change. Not a test.
## Run with: tests/run_views.sh. The options are explained there.

## Name to where the player stands (x, z), which way the camera looks and how
## far it tilts, in degrees. Yaw 0 looks north, to the way down.
const VIEWS: Dictionary = {
	"arrival": [Vector2(0.0, 98.0), 0.0, -10.0],
	"hill": [Vector2(-4.0, 70.0), 15.0, -22.0],
	"west_wood": [Vector2(-44.0, 76.0), 70.0, -8.0],
	"river": [Vector2(1.0, 19.0), 40.0, -14.0],
	"bridge": [Vector2(-85.0, 17.0), 0.0, -12.0],
	"ridge": [Vector2(0.0, -26.0), 0.0, -4.0],
	"back": [Vector2(-9.0, -37.0), 180.0, -10.0],
	"grove": [Vector2(0.0, -62.0), 0.0, 6.0],
	"play": [Vector2(-2.0, 33.0), 200.0, -34.0]}
## Seconds for the camera, the shadows and the sky to settle.
const _SETTLE: float = 0.6
## Frames drawn before a picture, so that shadows and the sky are up to date.
const _DRAWS: int = 12
## Seconds until the light of the collapse is there.
const _DOOM_TAKES: float = 4.0


func _get_scene_path() -> String:
	return "res://scenes/floors/forest.tscn"


func _run_tests() -> void:
	var options: Dictionary = {}
	for argument in OS.get_cmdline_user_args().slice(1):
		var pair: PackedStringArray = argument.split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1600, 900)
	# The run asks for the first move on arrival and pauses the game for it.
	while (arena.get_node("Run") as RunDirector).phase == RunDirector.Phase.CORE_ROOM or get_tree().paused:
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	arena.get_node("Run/Pacing").set_physics_process(false)
	arena.get_node("Run/Parties").set_physics_process(false)
	silence_abilities()
	(arena.get_node("Hud") as CanvasLayer).visible = options.has("hud")
	if options.has("mood"):
		(arena.get_node("Weather") as ForestWeather).put_on(load("res://resources/forest/moods/%s.tres" % options["mood"]))
	for hidden in String(options.get("hide", "")).split(",", false):
		(arena.get_node(hidden) as Node3D).visible = false
	if options.has("breach"):
		(arena.get_node("Run") as RunDirector).phase_changed.emit(RunDirector.Phase.BREACH)
		await get_tree().create_timer(_DOOM_TAKES).timeout
	spawner.spawn_rate = 80.0
	var wanted: PackedStringArray = String(options.get("views", "")).split(",", false)
	for view: String in VIEWS:
		if wanted.is_empty() or view in wanted:
			await _take(view, options)


func _take(view: String, options: Dictionary) -> void:
	var at: Vector3 = Vector3(VIEWS[view][0].x, 0.0, VIEWS[view][0].y)
	at.y = horde.nav.height_at(at) + 0.1
	await place(at)
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(deg_to_rad(VIEWS[view][1]), deg_to_rad(VIEWS[view][2]))
	if view == "play":
		spawner.target_count = int(options.get("crowd", "80"))
		await get_tree().create_timer(4.0).timeout
		# Warnings have to stand out on every ground.
		for step: Vector2 in [Vector2(0.0, 6.0), Vector2(-7.0, 4.0), Vector2(7.0, 4.0)]:
			var spot: Vector3 = at + Vector3(step.x, 0.0, -step.y).rotated(Vector3.UP, deg_to_rad(VIEWS[view][1]))
			Telegraph.circle(arena, Vector3(spot.x, horde.nav.height_at(spot), spot.z), 2.2, 3.0)
		Telegraph.line(arena, at, Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(VIEWS[view][1] - 90.0)), 6.0, 1.6, 3.0)
	await get_tree().create_timer(_SETTLE).timeout
	# macOS does not draw a window that is behind another one.
	for n in _DRAWS:
		await get_tree().process_frame
		RenderingServer.force_draw(false)
	var image: Image = get_viewport().get_texture().get_image()
	image.resize(1600, 900)
	image.save_png(String(options.get("out", "/tmp")).path_join("%s.png" % view))
	info("%s: window drawn by itself: %s, %d draw calls" % [view, DisplayServer.window_can_draw(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
