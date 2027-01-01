class_name SwordStreak
extends MeshInstance3D
## The tail of light behind a sword that is shot or falls. Visual only.
##
##   var streak: SwordStreak = SwordStreak.make(0.2, 5.0, school)
##   shot.add_child(streak)        the shot points along -Z
##   streak.grow(meters_flown)     every tick, so that it never reaches back past
##                                 where the sword began
##   streak.let_go()               the sword stopped: the tail stays and goes out

const _SHADER: Shader = preload("res://schools/blade/shared/sword_streak.gdshader")
const _GO_TIME: float = 0.16

var half_width: float = 0.2
var length: float = 5.0

var _shown: float = 0.1
var _luck: float = randf()


static func make(wide: float, long: float, school: int) -> SwordStreak:
	var streak: SwordStreak = SwordStreak.new()
	streak.half_width = wide
	streak.length = long
	streak.mesh = ArcMesh.get_band()
	streak.material_override = BladePaint.make(_SHADER, school)
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	streak.custom_aabb = AABB(Vector3(-1.0, -1.0, -1.0), Vector3(2.0, 2.0, long + 2.0))
	streak._show_tail(0.0)
	return streak


func grow(flown: float) -> void:
	_shown = clampf(flown, 0.1, length)
	_show_tail(0.0)


func let_go() -> void:
	reparent(Level.of(self))
	var tween: Tween = create_tween()
	tween.tween_method(_show_tail, 0.0, 1.0, _GO_TIME)
	tween.tween_callback(queue_free)


func _show_tail(gone: float) -> void:
	set_instance_shader_parameter("tail_now", Vector4(_shown, half_width, gone, _luck))
