extends Node
## Takes pictures of the player's dead in daylight or at night, without a level. Not
## a test. It runs in the back, like every film:
##   TEST=looks_raised tests/run_gallery.sh out=/some/dir bodies=warrior,knight
##
## Options, each as name=value:
##   bodies   names from RaisedBodies.Body, separated by commas (warrior)
##   sheet    turn: from all sides. poses: the walk and the strike. lineup: side by side
##            at their real sizes. face: the upper half from close by. cost: no
##            picture, but how long the graphics card draws fifty of them
##   from     a folder with .glb files to look at instead of the ones in the game
##   night=1  in the dark

const _DAY: String = "res://resources/forest/moods/clear_noon.tres"
const _NIGHT: String = "res://resources/arenas/practice_night.tres"
const _SIZE: Vector2i = Vector2i(1900, 860)
const _ARMY: int = 50
const _YAWS: Array[float] = [0.0, 35.0, 90.0, 180.0, 300.0]
## Walk phase, how much it strides, strike (0 to 1) and yaw in degrees.
const _POSES: Array[Array] = [
	[0.0, 0.0, 0.0, 30.0], [1.5, 1.0, 0.0, 30.0], [4.6, 1.0, 0.0, 30.0], [0.0, 0.0, 0.2, 30.0], [0.0, 0.0, 0.37, 30.0], [0.0, 0.0, 0.46, 30.0], [0.0, 0.0, 0.6, 30.0],
]

var _options: Dictionary = {"bodies": "warrior", "sheet": "turn", "out": "/tmp", "from": "", "night": "0"}
var _view: SubViewport = SubViewport.new()
var _stage: Node3D = Node3D.new()
## Kinds with another model. They are forgotten as soon as nobody holds them.
var _swapped: Array[BodyKind] = []


func _ready() -> void:
	for argument in OS.get_cmdline_user_args().slice(1):
		var pair: PackedStringArray = argument.split("=", true, 1)
		if pair.size() == 2:
			_options[pair[0]] = pair[1]
	RenderingServer.render_loop_enabled = false
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(480, 200)
	get_window().position = Vector2i(4000, 4000)
	_view.size = _SIZE
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_view.add_child(_stage)
	_light_stage()
	for body_name in String(_options["bodies"]).split(","):
		if _options["sheet"] == "cost":
			await _measure(body_name)
		elif _options["sheet"] != "lineup":
			await _take(PackedStringArray([body_name]))
	if _options["sheet"] == "lineup":
		await _take(String(_options["bodies"]).split(","))
	get_tree().quit()


## The time of an empty stage is taken off.
func _measure(body_name: String) -> void:
	var body: RaisedBodies.Body = RaisedBodies.Body.get(body_name.to_upper())
	_swap_model(body)
	var group: Node3D = Node3D.new()
	_stage.add_child(group)
	_add_camera(group, 16.0, 2.0)
	var bare: float = await _get_draw_time()
	for n in _ARMY:
		@warning_ignore("integer_division")
		_add_body(group, body, n % 10 * 1.6, [n * 0.7, 1.0, 0.0, n * 40.0], 1.0, -(n / 10) * 1.6)
	var full: float = await _get_draw_time()
	@warning_ignore("integer_division")
	var triangles: int = RaisedBodies.get_mesh(body).get_faces().size() / 3
	print("  INFO  %s: %d triangles, %d of them take %.2f ms" % [body_name, triangles, _ARMY, full - bare])
	group.free()


## Milliseconds on the graphics card, the middle one of many pictures.
func _get_draw_time() -> float:
	RenderingServer.viewport_set_measure_render_time(_view.get_viewport_rid(), true)
	var times: Array[float] = []
	for n in 60:
		await get_tree().process_frame
		RenderingServer.force_draw(false, 1.0 / 60.0)
		if n >= 20:
			times.append(RenderingServer.viewport_get_measured_render_time_gpu(_view.get_viewport_rid()))
	times.sort()
	@warning_ignore("integer_division")
	return times[times.size() / 2]


func _take(names: PackedStringArray) -> void:
	var group: Node3D = Node3D.new()
	_stage.add_child(group)
	var x: float = 0.0
	var tallest: float = 2.0
	var step: float = 1.65
	for body_name in names:
		var body: RaisedBodies.Body = RaisedBodies.Body.get(body_name.to_upper())
		_swap_model(body)
		if _options["sheet"] == "lineup":
			var size: float = RaisedBodies.get_shown_size(body)
			tallest = maxf(tallest, 2.0 * size)
			x += 0.85 * size
			_add_body(group, body, x, [0.0, 0.0, 0.0, 22.0], size)
			x += 0.85 * size
		else:
			var poses: Array = _POSES if _options["sheet"] == "poses" else _YAWS.map(func(yaw: float) -> Array: return [0.0, 0.0, 0.0, yaw])
			if _options["sheet"] == "face":
				poses = [[0.0, 0.0, 0.0, 8.0], [0.0, 0.0, 0.0, 50.0]]
				step = 1.3
			for pose: Array in poses:
				_add_body(group, body, x, pose, 1.0)
				x += step
	var camera: Camera3D = _add_camera(group, x - (0.0 if _options["sheet"] == "lineup" else step), tallest)
	for n in 6:
		await get_tree().process_frame
		RenderingServer.force_draw(false, 1.0 / 60.0)
	var file: String = String(_options["out"]).path_join("%s_%s%s.png" % ["_".join(names), _options["sheet"], "_night" if _options["night"] == "1" else ""])
	_view.get_texture().get_image().save_png(file)
	print("  INFO  ", file)
	camera.free()
	group.free()


func _swap_model(body: RaisedBodies.Body) -> void:
	if _options["from"] == "":
		return
	var file: String = String(_options["from"]).path_join("raised_%s.glb" % String(RaisedBodies.Body.find_key(body)).to_lower())
	if not FileAccess.file_exists(file):
		return
	var document: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	document.append_from_file(file, state)
	var scene: Node = document.generate_scene(state)
	for node in scene.find_children("*", "", true, false):
		node.owner = scene
	var packed: PackedScene = PackedScene.new()
	packed.pack(scene)
	_swapped.append(RaisedBodies.get_kind(body))
	_swapped[-1].model = packed
	scene.free()


func _add_body(group: Node3D, body: RaisedBodies.Body, x: float, pose: Array, size: float, z: float = 0.0) -> void:
	var batch: MultiMesh = PooledBatch.add_to(group, RaisedBodies.get_mesh(body), RaisedBodies.make_material(body, {"fire_color": SummonLooks.GLOW, "fire_hot": SummonLooks.GLOW.lerp(Color.WHITE, 0.5)}), 1, true)
	# Yaw 0 looks at the camera.
	var turn: Basis = Basis(Vector3.UP, PI + deg_to_rad(pose[3])).scaled(Vector3.ONE * size)
	batch.set_instance_transform(0, Transform3D(turn, Vector3(x, 0.0, z)))
	batch.set_instance_color(0, Color.WHITE)
	batch.set_instance_custom_data(0, Color(pose[0], pose[1], 0.0, pose[2]))
	batch.visible_instance_count = 1


func _light_stage() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Moon"
	sun.shadow_enabled = true
	_stage.add_child(sun)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = Environment.new()
	world.environment.glow_enabled = true
	_stage.add_child(world)
	var weather: ForestWeather = ForestWeather.new()
	weather.mood = load(_NIGHT if _options["night"] == "1" else _DAY)
	_stage.add_child(weather)
	if _options["night"] == "1":
		RenderingServer.global_shader_parameter_set(&"body_day", 0.0)
	var ground: StandardMaterial3D = StandardMaterial3D.new()
	ground.albedo_color = Color(0.36, 0.52, 0.16)
	var floor_mesh: PlaneMesh = PlaneMesh.new()
	floor_mesh.size = Vector2(60.0, 60.0)
	floor_mesh.material = ground
	var plane: MeshInstance3D = MeshInstance3D.new()
	plane.mesh = floor_mesh
	_stage.add_child(plane)


func _add_camera(group: Node3D, width: float, tallest: float) -> Camera3D:
	var camera: Camera3D = Camera3D.new()
	camera.fov = 22.0
	var high: float = maxf(tallest * 1.22, (width + 1.9) * _SIZE.y / _SIZE.x)
	var middle: float = tallest * 0.48
	if _options["sheet"] == "face":
		# From far away with a long lens: the game fades out whoever is close.
		camera.fov = 5.0
		high = 1.12
		middle = 1.45
	var away: float = high * 0.5 / tan(deg_to_rad(camera.fov * 0.5))
	group.add_child(camera)
	camera.look_at_from_position(Vector3(width * 0.5, middle + away * 0.10, away), Vector3(width * 0.5, middle, 0.0))
	camera.make_current()
	return camera
