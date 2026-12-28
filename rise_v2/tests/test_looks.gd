extends Node
## Takes pictures of enemy bodies in the forest's light, without a level. Not
## a test. Run with: tests/run_looks.sh
##
## Options, each as name=value:
##   enemies  their files in resources/enemies/, separated by commas (crawler)
##   sheet    turn: from all sides. poses: the walk, the blow and a hit.
##            states: burning, frozen and the rest. lineup: all of them side
##            by side at their real sizes. outlines: the same in black on mist
##   out      the folder for the picture

const _FOREST: String = "res://scenes/floors/forest.tscn"
const _SIZE: Vector2i = Vector2i(1800, 760)
## Walk phase, blow (0 to 1), hit flash and yaw in degrees of each pose.
const _POSES: Array[Array] = [
	[0.3, 0.0, 0.0, 40.0], [1.5, 0.0, 0.0, 40.0], [2.6, 0.0, 0.0, 40.0], [4.6, 0.0, 0.0, 40.0], [0.6, 0.5, 0.0, 40.0], [0.6, 0.7, 0.0, 40.0], [0.6, 0.0, 1.0, 40.0],
]
const _YAWS: Array[float] = [0.0, 35.0, 90.0, 180.0, 215.0]
## Bits of the last custom number, and blood. See shaders/body.gdshaderinc.
const _STATES: Array[Array] = [
	[0, 0.0], [0, 0.75], [15 << 11, 0.2], [6 << 15, 0.0], [15 << 15 | 5 << 19, 0.0], [1 << 22, 0.0], [3 << 22, 0.0], [1 << 3 | 1 << 6, 0.6],
]

var _options: Dictionary = {"enemies": "crawler", "sheet": "turn", "out": "/tmp"}
var _view: SubViewport = SubViewport.new()
var _stage: Node3D = Node3D.new()


func _ready() -> void:
	for argument in OS.get_cmdline_user_args().slice(1):
		var pair: PackedStringArray = argument.split("=", true, 1)
		if pair.size() == 2:
			_options[pair[0]] = pair[1]
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(480, 200)
	_view.size = _SIZE
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_view.add_child(_stage)
	_light_stage()
	var types: Array[EnemyType] = []
	for id in String(_options["enemies"]).split(","):
		types.append(load("res://resources/enemies/%s.tres" % id))
	var width: float = _fill_stage(types)
	_add_camera(width, types)
	for n in 12:
		await get_tree().process_frame
	var path: String = String(_options["out"]).path_join("%s_%s.png" % [String(_options["enemies"]).replace(",", "_"), _options["sheet"]])
	_view.get_texture().get_image().save_png(path)
	print("  INFO  ", path)
	get_tree().quit()


## Puts the bodies in a row. Returns how wide the row is.
func _fill_stage(types: Array[EnemyType]) -> float:
	var x: float = 0.0
	if _options["sheet"] in ["outlines", "lineup"]:
		for type in types:
			x += 0.9 * type.body_scale
			_add_body(type, x, 25.0, 0.7, 0.0, 0.0, 0, 0.0)
			x += 0.9 * type.body_scale
		return x
	var type: EnemyType = types[0]
	var step: float = 1.75 * type.body_scale
	match _options["sheet"]:
		"turn":
			for yaw in _YAWS:
				_add_body(type, x, yaw, 0.6, 0.0, 0.0, 0, 0.0)
				x += step
		"poses":
			for pose in _POSES:
				# A hit body stands further off: the one before it leans forward.
				x += pose[2] * step * 0.4
				_add_body(type, x, pose[3], pose[0], pose[1], pose[2], 0, 0.0)
				x += step
		"states":
			for state in _STATES:
				_add_body(type, x, 25.0, 0.6, 0.0, 0.0, state[0], state[1])
				x += step
	return x - step


func _add_body(type: EnemyType, x: float, yaw: float, phase: float, strike: float, flash: float, bits: int, blood: float) -> void:
	var kind: BodyKind = BodyKind.of(type)
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = MannequinMesh.build(MannequinSpec.ALL_PARTS, Vector3.ZERO, kind, true)
	batch.instance_count = 1
	# Yaw 0 looks at the camera.
	var turn: Basis = Basis(Vector3.UP, PI + deg_to_rad(yaw)).scaled(Vector3.ONE * type.body_scale)
	batch.set_instance_transform(0, Transform3D(turn, Vector3(x, 0.0, 0.0)))
	batch.set_instance_color(0, Color(type.tint.srgb_to_linear(), blood))
	batch.set_instance_custom_data(0, Color(phase, 1.0 + 2.0 * floorf(strike * 63.0) + 128.0, flash, float(bits)))
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = kind.make_material()
	if _options["sheet"] == "outlines":
		instance.material_override.shader = _make_black(instance.material_override.shader)
	_stage.add_child(instance)


## The same shader with its last word: everything is black.
func _make_black(shader: Shader) -> Shader:
	var black: Shader = Shader.new()
	black.code = shader.code.replace("#include", "#define OUTLINE\n#include")
	return black


## The moon and the mist of the forest.
func _light_stage() -> void:
	var forest: Node = (load(_FOREST) as PackedScene).instantiate()
	for light_name: String in ["Moon", "WorldEnvironment"]:
		var light: Node = forest.get_node(light_name)
		light.set_script(null)
		_stage.add_child(light.duplicate())
	forest.free()
	var floor_mesh: PlaneMesh = PlaneMesh.new()
	floor_mesh.size = Vector2(60.0, 60.0)
	var ground: StandardMaterial3D = StandardMaterial3D.new()
	ground.albedo_color = Color(0.09, 0.13, 0.13)
	floor_mesh.material = ground
	var plane: MeshInstance3D = MeshInstance3D.new()
	plane.mesh = floor_mesh
	_stage.add_child(plane)


func _add_camera(width: float, types: Array[EnemyType]) -> void:
	var tallest: float = 0.0
	for type in types:
		tallest = maxf(tallest, 2.0 * type.body_scale)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 24.0
	var tall_view: float = maxf(tallest * 1.25, (width + 2.6 * types[0].body_scale) * _SIZE.y / _SIZE.x)
	var away: float = tall_view * 0.5 / tan(deg_to_rad(camera.fov * 0.5))
	_stage.add_child(camera)
	camera.look_at_from_position(Vector3(width * 0.5, tallest * 0.5 + away * 0.13, away), Vector3(width * 0.5, tallest * 0.45, 0.0))
	camera.make_current()
