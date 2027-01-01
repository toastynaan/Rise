extends "res://tests/test_harness.gd"
## Takes pictures of one kind of enemy being cut apart in the forest, in slow
## motion. Not a test. Run with: tests/run_looks.sh sheet=deaths enemies=crawler
##
## From left to right: a cut at the neck, at the waist, slanted through the
## waist and an arm, at the hips, a blunt blow far too hard, and cuts that it
## survives.

const _GAP: float = 1.9
## Seconds after the blow, in game time.
const _TIMES: Array[float] = [0.07, 0.22, 0.5, 2.2]
const _SIZE: Vector2i = Vector2i(1600, 700)

var _options: Dictionary = {"enemies": "crawler", "out": "/tmp"}
## The pictures have their own size, whatever size the window opens at.
var _picture: SubViewport = SubViewport.new()


func _get_scene_path() -> String:
	return "res://scenes/floors/forest.tscn"


## A covered window stops drawing, and then blood hangs still in the air. So
## this tool draws every frame itself.
func _draw_frame() -> void:
	RenderingServer.force_draw(false, get_process_delta_time())


func _run_tests() -> void:
	RenderingServer.render_loop_enabled = false
	get_tree().process_frame.connect(_draw_frame)
	for argument in OS.get_cmdline_user_args().slice(1):
		var pair: PackedStringArray = argument.split("=", true, 1)
		if pair.size() == 2:
			_options[pair[0]] = pair[1]
	await get_tree().create_timer(1.5).timeout
	arena.get_node("Run/Pacing").set_physics_process(false)
	silence_abilities()
	await clear_horde()
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).hide()
	var middle: Vector3 = player.global_position + Vector3(0.0, 0.0, -1.0)
	middle.y = horde.nav.height_at(middle)
	player.hide()
	orbs.hide()
	_add_camera(middle)
	var type_id: int = _find_type()
	for n in 6:
		_spawn(type_id, middle + Vector3((n - 2.5) * _GAP, 0.0, 0.0))
	await frames(20)
	_strike_all()
	Engine.time_scale = 0.12
	var before: float = 0.0
	for n in _TIMES.size():
		if n == _TIMES.size() - 1:
			Engine.time_scale = 1.0
		await get_tree().create_timer(_TIMES[n] - before).timeout
		before = _TIMES[n]
		var path: String = String(_options["out"]).path_join("%s_deaths_%d.png" % [_options["enemies"], n])
		_picture.get_texture().get_image().save_png(path)
		info(path)
	Engine.time_scale = 1.0


func _find_type() -> int:
	var wanted: EnemyType = load("res://resources/enemies/%s.tres" % _options["enemies"])
	return horde.enemy_types.find(wanted)


func _spawn(type_id: int, spot: Vector3) -> void:
	spot.y = horde.nav.height_at(spot)
	horde.spawn(type_id, spot)
	var index: int = horde.get_count() - 1
	horde.agents.yaws[index] = PI + randf_range(-0.5, 0.5)
	horde.bodies.hold(index, 30.0)


func _strike_all() -> void:
	var heights: Array[float] = [SliceRules.CUT_AT_NECK, SliceRules.CUT_AT_WAIST, SliceRules.CUT_AT_WAIST, SliceRules.CUT_AT_HIPS]
	for n in horde.get_count():
		var full: float = horde.agents.max_healths[n]
		var hit: HitInfo = HitInfo.new()
		hit.damage = full * 1.1
		hit.force = 5.0
		hit.lift = 0.5
		if n < heights.size():
			hit.kind = HitInfo.Kind.CUT
			hit.cut_height = heights[n]
			hit.cut_diagonal = n == 2
		elif n == 4:
			hit.damage = full * 4.0
		else:
			hit.kind = HitInfo.Kind.CUT
			hit.damage = full * 0.65
			hit.force = 0.0
		horde.damage_agent(n, hit, Vector3(0.35, 0.0, -1.0).normalized())


func _add_camera(middle: Vector3) -> void:
	var camera: Camera3D = Camera3D.new()
	camera.fov = 35.0
	_picture.size = _SIZE
	_picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_picture.msaa_3d = Viewport.MSAA_4X
	arena.add_child(_picture)
	_picture.add_child(camera)
	camera.look_at_from_position(middle + Vector3(0.0, 2.2, 8.4), middle + Vector3(0.0, 1.1, 0.0))
	camera.make_current()
