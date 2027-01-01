class_name FireStreak
extends MeshInstance3D
## A thin streak of fire for things that fly fast. Visual only. Its tip is where
## the node is, and the tail grows out behind it as it flies.
##
##   var streak: FireStreak = FireStreak.make(0.1, 1.4)
##   add_child(streak)
##   streak.fly(velocity)     every tick

const _SHADER: Shader = preload("res://schools/fire/shared/fire_streak.gdshader")

static var _paint: ShaderMaterial
static var _card: QuadMesh

var half_width: float = 0.1
var length: float = 1.2

var _flown: float = 0.0
var _luck: float = randf()


## `white` is how white-hot it is, from 0 to 1.
static func make(wide: float, long: float, white: float = 0.0) -> FireStreak:
	if _paint == null:
		_paint = FlameMeshes.make_paint(_SHADER)
		_card = QuadMesh.new()
	var streak: FireStreak = FireStreak.new()
	streak.half_width = wide
	streak.length = long
	streak.mesh = _card
	streak.material_override = _paint
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	streak.custom_aabb = AABB(Vector3.ONE * -long, Vector3.ONE * long * 2.0)
	streak.set_instance_shader_parameter("white", white)
	streak._show_shape()
	return streak


func fly(velocity: Vector3) -> void:
	if velocity.length_squared() < 0.0001:
		return
	var up: Vector3 = Vector3.UP
	if absf(velocity.normalized().y) > 0.98:
		up = Vector3.FORWARD
	global_basis = Basis.looking_at(velocity, up)
	_flown += velocity.length() * get_physics_process_delta_time()
	_show_shape()


func _show_shape() -> void:
	set_instance_shader_parameter("shape", Vector4(half_width, length, clampf(_flown / length, 0.05, 1.0), _luck))
