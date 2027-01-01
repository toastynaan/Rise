class_name SteelShards
extends MultiMeshInstance3D
## Draws every splinter of light and steel in one batch: those that a cut tears
## out of the ground, and those of a sword that breaks. Visual only.
##
##   SteelShards.fly(self, place, velocity, 0.6, school)
##   SteelShards.fly(self, place, velocity, 0.6, school, SteelShards.Kind.DARK)
##   SteelShards.burst(self, place, way, spread, speed, 0.7, 20, school)
##
## A splinter is added once. Its shader then works out where it is. With more
## than _MOST in the air the oldest makes room.

enum Kind {
	## White-hot. Most of them.
	BRIGHT,
	## A dark one, so that the bright ones stand out on sunny grass.
	DARK,
	## A glint that hangs in the air and turns.
	GLINT,
}

const _GROUP: StringName = &"steel_shards"
const _SHADER: Shader = preload("res://schools/blade/shared/steel_shards.gdshader")
const _MOST: int = 420
const _DRAG: float = 5.5
const _FALL: float = 9.0

var _next: int = 0
var _clock: float = 1.0
var _paint: ShaderMaterial = ShaderMaterial.new()


static func fly(source: Node, place: Vector3, velocity: Vector3, length: float, school: int, kind: Kind = Kind.BRIGHT, seconds: float = 0.42) -> void:
	_find(source)._add(place, velocity, length, school, kind, seconds)


## Many at once, along `way`. `spread` is how wide they fan out: 0 is one line,
## 1 is half a ball.
static func burst(source: Node, place: Vector3, way: Vector3, spread: float, speed: float, length: float, count: int, school: int) -> void:
	var shards: SteelShards = _find(source)
	for n in count:
		var aside: Vector3 = Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0)).normalized()
		var out: Vector3 = (way + aside * spread).normalized() * speed * randf_range(0.45, 1.25)
		var kind: Kind = Kind.DARK if n % 5 < 2 else Kind.BRIGHT
		shards._add(place, out, length * randf_range(0.5, 1.25), school, kind, 0.42)


static func _find(source: Node) -> SteelShards:
	var shards: SteelShards = source.get_tree().get_first_node_in_group(_GROUP) as SteelShards
	if shards == null:
		shards = SteelShards.new()
		shards.add_to_group(_GROUP)
		Level.of(source).add_child(shards)
	return shards


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	_paint.shader = _SHADER
	_paint.set_shader_parameter("inks", SchoolPaint.to_linear(SchoolPaint.INK))
	_paint.set_shader_parameter("deeps", SchoolPaint.to_linear(SchoolPaint.DEEP))
	_paint.set_shader_parameter("mids", SchoolPaint.to_linear(SchoolPaint.MID))
	_paint.set_shader_parameter("cores", SchoolPaint.to_linear(SchoolPaint.CORE))
	material_override = _paint
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(2.0, 2.0)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = card
	multimesh.instance_count = _MOST
	multimesh.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	for n in _MOST:
		multimesh.set_instance_custom_data(n, Color(-100.0, 0.1, 0.0, 0.0))


func _process(delta: float) -> void:
	_clock += delta
	_paint.set_shader_parameter("now", _clock)


func _add(place: Vector3, velocity: Vector3, length: float, school: int, kind: Kind, seconds: float) -> void:
	var fall: float = _FALL
	if kind == Kind.GLINT:
		fall = 1.0
	var numbers: Vector3 = Vector3(_DRAG, fall, length)
	multimesh.set_instance_transform(_next, Transform3D(Basis(velocity, numbers, Vector3.BACK), place))
	multimesh.set_instance_color(_next, Color(school, 0.0, 0.0, 1.0))
	multimesh.set_instance_custom_data(_next, Color(_clock, seconds * randf_range(0.65, 1.3), randf(), kind))
	_next = (_next + 1) % _MOST
