extends Node
## Takes pictures of a playable character, without a level. Not a test. It runs in
## the back, like every film:
##   TEST=looks_kindled tests/run_gallery.sh out=/some/dir
##
## Options, each as name=value:
##   body     the_kindled (or the_risen)
##   sheet    turn: from all sides. run: on the run, as the camera sees it, and from
##            other sides. face: close up. moves: the other clips
##   tone     a Fusion that changes the fire: hellfire, soulflame, divine_flame
##   power    0 to 1, how strong he is (0.1)
##   night=1  in the dark

const _DAY: String = "res://resources/forest/moods/clear_noon.tres"
const _NIGHT: String = "res://resources/arenas/practice_night.tres"
const _SIZE: Vector2i = Vector2i(1900, 860)
## Yaw and pitch of the camera, in degrees. Yaw 0 looks at the face.
const _VIEWS: Dictionary[String, Array] = {
	"turn": [[0.0, -4.0], [40.0, -4.0], [90.0, -4.0], [140.0, -8.0], [180.0, -20.0]],
	"run": [[180.0, -20.0], [150.0, -12.0], [90.0, -4.0], [30.0, -4.0], [0.0, -4.0]],
	"face": [[0.0, 0.0], [45.0, 0.0], [180.0, -12.0]],
	"moves": [[150.0, -12.0], [150.0, -12.0], [60.0, -6.0], [60.0, -6.0], [150.0, -12.0]],
}
const _MOVES: Array[String] = ["air", "slide", "slide", "dash", "surf"]

var _options: Dictionary = {"body": "the_kindled", "sheet": "turn", "out": "/tmp", "night": "0", "tone": "", "power": "0.1"}
var _view: SubViewport = SubViewport.new()


func _ready() -> void:
	for argument in OS.get_cmdline_user_args().slice(1):
		var pair: PackedStringArray = argument.split("=", true, 1)
		if pair.size() == 2:
			_options[pair[0]] = pair[1]
	RenderingServer.render_loop_enabled = false
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(480, 200)
	get_window().position = Vector2i(4000, 4000)
	var views: Array = _VIEWS[_options["sheet"]]
	@warning_ignore("integer_division")
	_view.size = Vector2i(_SIZE.x / views.size(), _SIZE.y)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_light_stage()
	var sheet: Image = Image.create_empty(_view.size.x * views.size(), _SIZE.y, false, Image.FORMAT_RGB8)
	for n in views.size():
		var picture: Image = await _take(views[n], _MOVES[n] if _options["sheet"] == "moves" else "")
		picture.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, _view.size), Vector2i(_view.size.x * n, 0))
	var file: String = String(_options["out"]).path_join("%s_%s%s%s.png" % [_options["body"], _options["sheet"], _options["tone"], "_night" if _options["night"] == "1" else ""])
	sheet.save_png(file)
	print("  INFO  ", file)
	get_tree().quit()


func _take(view: Array, move: String) -> Image:
	var body: RisenBody = (load("res://scenes/player/%s.tscn" % _options["body"]) as PackedScene).instantiate() as RisenBody
	# It asks its parent how far a slide tilts him.
	var stand: Node3D = Node3D.new()
	# It is moved in every picture and not in every physics tick.
	stand.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	stand.add_child(body)
	_view.add_child(stand)
	body.look.set("power", float(_options["power"]))
	if _options["tone"] != "":
		var colors: Array = FlameTone._FUSIONS[StringName(_options["tone"])]
		body.look.call("_paint", FlameTone.new(colors[0], (colors[1] as Color).lerp(colors[0], 0.4), colors[1], colors[2]))
	var is_running: bool = _options["sheet"] == "run"
	if is_running:
		body.tree.set("parameters/ground/blend_amount", 1.0)
		body.tree.set("parameters/move/blend_position", 1.0)
	if move != "":
		body.tree.set("parameters/stance/transition_request", move)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 22.0
	_view.add_child(camera)
	camera.make_current()
	var speed: float = {"": 0.0, "air": 5.0, "slide": 13.0, "dash": 18.0, "surf": 13.0}[move]
	if is_running:
		speed = 7.5
	for n in 75:
		stand.position += Vector3.FORWARD * speed / 60.0
		if move == "air":
			stand.position.y = 1.0
		_aim(camera, stand.position, view)
		await get_tree().process_frame
		RenderingServer.force_draw(false, 1.0 / 60.0)
	var picture: Image = _view.get_texture().get_image()
	camera.free()
	stand.free()
	return picture


func _aim(camera: Camera3D, place: Vector3, view: Array) -> void:
	var high: float = 2.9
	var middle: Vector3 = place + Vector3.UP * 1.25
	if _options["sheet"] == "face":
		high = 1.25
		middle = place + Vector3.UP * 1.80
	var away: float = high * 0.5 / tan(deg_to_rad(camera.fov * 0.5))
	# He looks to -Z.
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(-view[1])).rotated(Vector3.UP, deg_to_rad(view[0]))
	camera.look_at_from_position(middle + way * away, middle)


func _light_stage() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Moon"
	sun.shadow_enabled = true
	_view.add_child(sun)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = Environment.new()
	world.environment.glow_enabled = true
	_view.add_child(world)
	var weather: ForestWeather = ForestWeather.new()
	weather.mood = load(_NIGHT if _options["night"] == "1" else _DAY)
	_view.add_child(weather)
	if _options["night"] == "1":
		RenderingServer.global_shader_parameter_set(&"body_day", 0.0)
	var ground: StandardMaterial3D = StandardMaterial3D.new()
	ground.albedo_color = Color(0.36, 0.52, 0.16)
	var floor_mesh: PlaneMesh = PlaneMesh.new()
	floor_mesh.size = Vector2(160.0, 160.0)
	floor_mesh.material = ground
	var plane: MeshInstance3D = MeshInstance3D.new()
	plane.mesh = floor_mesh
	_view.add_child(plane)
