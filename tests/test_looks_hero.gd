extends "res://tests/test_harness.gd"
## Takes pictures of the chosen character while he is played: he stands, runs,
## slides on the flat, slides downhill and jumps off a slide. Not a test. It runs
## in the back, like every film:
##   TEST=looks_hero tests/run_gallery.sh out=/some/dir hero=the_snowbound
##
## The upper row is what the player's camera sees. The lower row is from the side.

const _MOOD: String = "res://resources/forest/moods/clear_noon.tres"
const _SIZE: Vector2i = Vector2i(460, 480)
const _FLOOR_Y: float = 60.0
## How steep the hill is, in degrees.
const _HILL: float = 17.0
const _HILL_AT: float = -60.0

var _view: SubViewport = SubViewport.new()
var _camera: Camera3D = Camera3D.new()
var _sheet: Image
var _column: int = 0


func _run_tests() -> void:
	RenderingServer.render_loop_enabled = false
	get_window().size = Vector2i(480, 200)
	get_window().position = Vector2i(4000, 4000)
	_light_stage()
	_build_ground()
	_view.size = _SIZE
	_view.msaa_3d = Viewport.MSAA_4X
	_view.world_3d = player.get_world_3d()
	add_child(_view)
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view.add_child(_camera)
	_sheet = Image.create_empty(_SIZE.x * 6, _SIZE.y * 2, false, Image.FORMAT_RGB8)

	player.get_node("CameraPivot").rotation.y = 0.0
	await place(Vector3(0.0, _FLOOR_Y + 0.1, 0.0))
	await frames(60)
	await _take()
	Input.action_press("move_forward")
	await frames(70)
	await _take()
	player.slide.press()
	await frames(16)
	await _take()
	player.slide.release()
	while player.global_position.z > _HILL_AT - 2.0:
		await physics_frame
	player.slide.press()
	await frames(50)
	await _take()
	player.get_node("Jump").request()
	await frames(16)
	await _take()
	await frames(40)
	player.slide.release()
	await frames(20)
	await _take()
	var file: String = "/tmp"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("out="):
			file = argument.trim_prefix("out=")
	file = file.path_join("play_%s.png" % Heroes.current.id)
	_sheet.save_png(file)
	info(file)


func _take() -> void:
	await get_tree().process_frame
	# Not the interpolated place: that is stale unless it is asked for every frame.
	var middle: Vector3 = player.global_position + Vector3.UP * 1.1
	var turn: Basis = Basis(Vector3.UP, (player.get_node("VisualRoot") as Node3D).global_rotation.y)
	var views: Array[Array] = [[Vector3(0.0, 1.9, 4.6), 52.0], [Vector3(-4.6, 0.7, -1.6), 38.0]]
	for row in views.size():
		_camera.fov = views[row][1]
		_camera.look_at_from_position(middle + turn * (views[row][0] as Vector3), middle)
		# Or the picture is taken from where the camera was before.
		_camera.force_update_transform()
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		RenderingServer.force_draw(false, 1.0 / 60.0)
		var picture: Image = _view.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		_sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, _SIZE), Vector2i(_SIZE.x * _column, _SIZE.y * row))
	_column += 1
	await get_tree().process_frame


func _build_ground() -> void:
	_add_slab(Vector3(0.0, _FLOOR_Y, _HILL_AT * 0.5 + 20.0), absf(_HILL_AT) + 40.0, 0.0)
	var long: float = 160.0
	var tilt: float = deg_to_rad(_HILL)
	_add_slab(Vector3(0.0, _FLOOR_Y - sin(tilt) * long * 0.5, _HILL_AT - cos(tilt) * long * 0.5), long, -tilt)


## A flat piece of ground whose upper side goes through `at`.
func _add_slab(at: Vector3, long: float, tilt: float) -> void:
	var size: Vector3 = Vector3(60.0, 1.0, long)
	var slab: StaticBody3D = StaticBody3D.new()
	slab.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	slab.add_child(shape)
	var seen: MeshInstance3D = MeshInstance3D.new()
	seen.mesh = BoxMesh.new()
	(seen.mesh as BoxMesh).size = size
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Color(0.36, 0.52, 0.16)
	seen.material_override = paint
	slab.add_child(seen)
	arena.add_child(slab)
	slab.rotation.x = tilt
	slab.global_position = at - slab.global_basis.y * 0.5


func _light_stage() -> void:
	for lamp in arena.find_children("*", "DirectionalLight3D", true, false) + arena.find_children("*", "WorldEnvironment", true, false):
		lamp.free()
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Moon"
	sun.shadow_enabled = true
	arena.add_child(sun)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = Environment.new()
	world.environment.glow_enabled = true
	arena.add_child(world)
	var weather: ForestWeather = ForestWeather.new()
	weather.mood = load(_MOOD)
	arena.add_child(weather)
