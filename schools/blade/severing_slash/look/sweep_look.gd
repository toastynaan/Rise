class_name SweepLook
extends MeshInstance3D
## What one sees of a Severing Slash. Visual only.
##
##   var look: SweepLook = SweepLook.make(3.4, 4.9, 1.0, school)
##   sweep.add_child(look)          it goes wherever `sweep` goes
##   look.play(0.1)                 seconds it takes to come round
##
## Its middle is along -Z. It races round to the right, or to the left with
## `turn` -1, and frees itself when it has come apart.

const _SHADER: Shader = preload("res://schools/blade/severing_slash/look/sweep.gdshader")
## How much of it is there on the first picture.
const _FIRST_SHOWN: float = 0.35
const _HOLD_TIME: float = 0.04
const _GO_TIME: float = 0.24
const _SPLINTERS: int = 9
## The broad part lies this much before the middle, in radians. The shader has the
## same number.
const _EARLY: float = 1.1

var radius: float = 3.4
var span: float = 4.9
var turn: float = 1.0
var school: int = Schools.School.BLADE

var _seed: float = randf() * 20.0


static func make(its_radius: float, its_span: float, its_turn: float, its_school: int, weight: float = 1.0) -> SweepLook:
	var look: SweepLook = SweepLook.new()
	look.radius = its_radius
	look.span = its_span
	look.turn = its_turn
	look.school = its_school
	look.mesh = ArcMesh.get_band()
	look.material_override = BladePaint.make(_SHADER, its_school)
	look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.custom_aabb = AABB(Vector3(-1.3, -0.5, -1.3), Vector3(2.6, 1.0, 2.6))
	look.scale = Vector3(its_radius * its_turn, its_radius, its_radius)
	look.set_instance_shader_parameter("weight", weight)
	look._show_progress(_FIRST_SHOWN)
	return look


func play(seconds: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_method(_show_progress, _FIRST_SHOWN, 1.0, seconds)
	tween.tween_callback(_throw_splinters)
	tween.tween_interval(_HOLD_TIME)
	tween.tween_method(_show_progress, 1.0, 2.0, _GO_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(queue_free)


func _show_progress(progress: float) -> void:
	set_instance_shader_parameter("stroke_now", Vector4(progress, span, _seed, radius))


## Splinters fly on from its point, the way the blade went.
func _throw_splinters() -> void:
	for n in _SPLINTERS:
		var angle: float = (randf_range(0.66, 1.0) - 0.5) * span - _EARLY
		var out: Vector3 = Vector3(sin(angle), 0.0, -cos(angle))
		var onward: Vector3 = out + Vector3(cos(angle), 0.0, sin(angle)) * 0.25 + out * 0.08
		var place: Vector3 = global_transform * out
		var way: Vector3 = (global_transform * onward - place).normalized()
		SteelShards.fly(self, place, (way + Vector3.UP * randf_range(-0.1, 0.35)) * randf_range(6.0, 15.0), randf_range(0.3, 0.7), school)
