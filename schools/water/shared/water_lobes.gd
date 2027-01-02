class_name WaterLobes
extends MultiMeshInstance3D
## Every lobe of water in a level, in one batch: fat round tongues with foam and torn
## points along their tops. Waves, splashes, rings and spouts are made of them. Visual only.
##
##   WaterLobes.of(self).add(foot, 0.8, 1.2, way * 0.4, 0.5)
##
## A lobe shoots up, leans, and comes apart. Its shader does all of that.

const _GROUP: String = "water_lobes"
const _SHADER: Shader = preload("res://schools/water/shared/lobe.gdshader")
## With more than this many, the oldest make room.
const _MOST: int = 700
const _ROWS: int = 7

var _next: int = 0
var _now: float = 0.0
var _paint: ShaderMaterial = ShaderMaterial.new()


## The one that all water of the level shares.
static func of(source: Node) -> WaterLobes:
	var lobes: WaterLobes = source.get_tree().get_first_node_in_group(_GROUP) as WaterLobes
	if lobes == null:
		lobes = WaterLobes.new()
		Level.of(source).add_child(lobes)
	return lobes


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0
	_paint.shader = _SHADER
	material_override = _paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _make_card()
	multimesh.instance_count = _MOST
	for n in _MOST:
		multimesh.set_instance_custom_data(n, Color(-100.0, 0.0, 0.01, 0.0))


func _process(delta: float) -> void:
	_now += delta
	_paint.set_shader_parameter("now", _now)


## `lean` is how far its top hangs over, in heights. `pace` moves its foot, in m/s.
func add(foot: Vector3, width: float, height: float, lean: Vector3, seconds: float, delay: float = 0.0, pace: Vector3 = Vector3.ZERO, dark: float = 0.0) -> void:
	multimesh.set_instance_transform(_next, Transform3D(Basis(lean, Vector3(width, height, dark), pace), foot))
	multimesh.set_instance_custom_data(_next, Color(_now + delay, randf(), seconds * randf_range(0.85, 1.15), 0.0))
	_next = (_next + 1) % _MOST


## A card 1 m wide and high, on its lower edge, cut into rows so that it can bend.
static func _make_card() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in _ROWS:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3(corner.x - 0.5, float(row + corner.y) / _ROWS, 0.0))
	return tool.commit()
