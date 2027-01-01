extends "res://tests/test_harness.gd"
## Takes one picture from each of a few places in a world. Not a test.
## Run with: tests/run_floor_views.sh. The options are explained there.

const _SETTLE: float = 0.7
const _DRAWS: int = 12

var _options: Dictionary = {}


func _get_scene_path() -> String:
	return Ascent.FLOORS[Ascent.depth - 1]


func _main() -> void:
	for argument in OS.get_cmdline_user_args().slice(1):
		var pair: PackedStringArray = argument.split("=", true, 1)
		if pair.size() == 2:
			_options[pair[0]] = pair[1]
	Ascent.depth = int(_options.get("floor", "2"))
	# Off the screen, so that nobody at the machine is disturbed.
	get_window().mode = Window.MODE_WINDOWED
	get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	get_window().size = Vector2i(1600, 900)
	get_window().position = Vector2i(-6000, 200)
	await super()


func _run_tests() -> void:
	var run: RunDirector = arena.get_node("Run")
	while run.phase == RunDirector.Phase.CORE_ROOM or get_tree().paused:
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	arena.get_node("Run/Pacing").set_physics_process(false)
	arena.get_node("Run/Parties").set_physics_process(false)
	silence_abilities()
	(arena.get_node("Hud") as CanvasLayer).visible = _options.has("hud")
	for hidden in String(_options.get("hide", "")).split(",", false):
		(arena.get_node(hidden) as Node3D).visible = false
	if _options.has("breach"):
		run.phase_changed.emit(RunDirector.Phase.BREACH)
		await get_tree().create_timer(4.0).timeout
	var views: Dictionary = (arena as WorldFloor).get_views()
	if _options.has("at"):
		var numbers: PackedStringArray = String(_options["at"]).split(":")
		views = {"at_%s" % _options["at"].replace(":", "_"): [Vector2(float(numbers[0]), float(numbers[1])), float(numbers[2]), float(numbers[3])]}
	if _options.has("near"):
		views = {"near_%s" % _options["near"]: _stand_near(_options["near"])}
	var wanted: PackedStringArray = String(_options.get("views", "")).split(",", false)
	for view: String in views:
		if wanted.is_empty() or view in wanted:
			await _take(view, views[view])


## South of the first thing whose script has this class_name, looking at it.
func _stand_near(kind: String) -> Array:
	for node in arena.find_children("*", "Node3D", true, false):
		var script: Script = node.get_script()
		if script != null and script.get_global_name() == kind:
			var at: Vector3 = (node as Node3D).global_position
			return [Vector2(at.x, at.z + float(_options.get("away", "7"))), 0.0, -14.0]
	info("no %s in this world" % kind)
	return [Vector2.ZERO, 0.0, 0.0]


## Kills this many of the nearest enemies, to see what follows.
func _kill(count: int) -> void:
	for n in count:
		var nearest: int = -1
		var gap: float = INF
		for index in horde.agents.count:
			var way: float = horde.agents.positions[index].distance_to(player.global_position)
			if way < gap and horde.agents.healths[index] > 0.0:
				gap = way
				nearest = index
		if nearest == -1:
			return
		var hit: HitInfo = HitInfo.new()
		hit.damage = horde.agents.max_healths[nearest] * 2.0
		horde.damage_agent(nearest, hit, Vector3.FORWARD)


func _take(view: String, where: Array) -> void:
	var at: Vector3 = Vector3(where[0].x, 0.0, where[0].y)
	at.y = horde.nav.height_at(at) + 0.1
	await place(at)
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(deg_to_rad(where[1]), deg_to_rad(where[2]))
	if _options.has("crowd"):
		spawner.spawn_rate = 80.0
		spawner.target_count = int(_options["crowd"])
		await get_tree().create_timer(4.0).timeout
	if _options.has("build"):
		for id: String in String(_options["build"]).split(","):
			TrainingBuild.set_ability(player, StringName(id), 2)
		await get_tree().create_timer(float(_options.get("fight", "2"))).timeout
	if _options.has("blast"):
		Destruction.blast(get_tree(), at + Vector3.UP, float(_options["blast"]), 30.0)
	if _options.has("kill"):
		_kill(int(_options["kill"]))
	await get_tree().create_timer(_SETTLE).timeout
	for n in _DRAWS:
		await get_tree().process_frame
		RenderingServer.force_draw(false)
	var image: Image = get_viewport().get_texture().get_image()
	image.resize(1280, roundi(1280.0 * image.get_height() / image.get_width()), Image.INTERPOLATE_LANCZOS)
	image.save_png(String(_options.get("out", "/tmp")).path_join("%s.png" % view))
	info("%s: %d draw calls, %d lights" % [view, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), arena.find_children("*", "OmniLight3D", true, false).size()])
