class_name SoulFlames
extends MultiMeshInstance3D
## Every burst of soul fire in a level, in one batch: green flames torn into points,
## with a black heart. Visual only.
##
##   SoulFlames.of(self).add(foot, 0.8, 1.1, way * 0.3, 0.4)
##
## A flame shoots up, jumps about and comes apart. Its shader does all of that.
## NecroFx has whole effects made of them.

const _GROUP: String = "soul_flames"
const _SHADER: Shader = preload("res://schools/necromancy/shared/soul_flame.gdshader")
## With more than this many, the oldest make room.
const _MOST: int = 400
## A card is cut into rows, so that it can bend.
const _ROWS: int = 5

var _next: int = 0
var _now: float = 0.0
var _paint: ShaderMaterial = ShaderMaterial.new()


## The one that the whole level shares.
static func of(source: Node) -> SoulFlames:
	var flames: SoulFlames = source.get_tree().get_first_node_in_group(_GROUP) as SoulFlames
	if flames == null:
		flames = SoulFlames.new()
		Level.of(source).add_child(flames)
	return flames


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
	var card: PlaneMesh = PlaneMesh.new()
	card.orientation = PlaneMesh.FACE_Z
	card.size = Vector2.ONE
	card.subdivide_depth = _ROWS
	card.center_offset = Vector3(0.0, 0.5, 0.0)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = card
	multimesh.instance_count = _MOST
	for n in _MOST:
		multimesh.set_instance_custom_data(n, Color(-100.0, 0.0, 0.01, 0.0))


func _process(delta: float) -> void:
	_now += delta
	_paint.set_shader_parameter("now", _now)


## `lean` is how far its top hangs over, in heights. `pace` moves its foot, in m/s.
## `black` at 1 is smoke: only its border burns.
func add(foot: Vector3, width: float, height: float, lean: Vector3, seconds: float, delay: float = 0.0, pace: Vector3 = Vector3.ZERO, black: float = 0.0) -> void:
	multimesh.set_instance_transform(_next, Transform3D(Basis(lean, Vector3(width, height, black), pace), foot))
	multimesh.set_instance_custom_data(_next, Color(_now + delay, randf(), seconds * randf_range(0.85, 1.15), 0.0))
	_next = (_next + 1) % _MOST
