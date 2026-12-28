class_name BladeArc
extends MeshInstance3D
## One sweep of a blade: a painted crescent that races round and comes apart.
##
## Made in code with BladeArc.spawn(). It frees itself when done.
## Visual only. Removing it changes nothing about gameplay.

const ARC_SHADER: Shader = preload("res://shaders/blade_arc.gdshader")
const _SWEEP_TIME: float = 0.07
const _HOLD_TIME: float = 0.03
const _FADE_TIME: float = 0.22
const _FIRST_SHOWN: float = 0.3
## Width of the stroke in meters, and its limits as a share of the radius.
const _WIDTH: float = 0.72
const _THINNEST: float = 0.1
const _WIDEST: float = 0.36
const _HEAVIEST: float = 0.5

static var _quad: PlaneMesh


## Shows an arc around `center`. It bulges toward `forward` and lies in the
## plane that `forward` and `side` span, so a `side` of UP is a chop.
## `school` picks its paint.
static func spawn(level: Node, center: Vector3, forward: Vector3, side: Vector3, radius: float, sweep: float = 2.6, school: int = Schools.School.BLADE) -> BladeArc:
	var arc: BladeArc = BladeArc.new()
	level.add_child(arc)
	arc._play(center, forward.normalized(), side.normalized(), radius, sweep)
	arc.paint(school)
	return arc


## Changes its paint to that of a school.
func paint(school: int) -> void:
	SchoolPaint.fill(material_override as ShaderMaterial, school)


## Makes the stroke wider, for a heavy blow.
func widen(times: float) -> BladeArc:
	var material: ShaderMaterial = material_override as ShaderMaterial
	material.set_shader_parameter("thickness", minf(float(material.get_shader_parameter("thickness")) * times, _HEAVIEST))
	return self


func _play(center: Vector3, forward: Vector3, side: Vector3, radius: float, sweep: float) -> void:
	if _quad == null:
		_quad = PlaneMesh.new()
		_quad.size = Vector2(2.0, 2.0)
	mesh = _quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var normal: Vector3 = side.cross(forward).normalized()
	side = forward.cross(normal)
	global_transform = Transform3D(Basis(side * radius, normal * radius, -forward * radius), center)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = ARC_SHADER
	material.set_shader_parameter("sweep", sweep)
	material.set_shader_parameter("seed", randf() * 20.0)
	material.set_shader_parameter("thickness", clampf(_WIDTH / radius, _THINNEST, _WIDEST))
	material_override = material
	# The sweep goes on through a hit stop, so the world stands still with the
	# whole cut in it.
	_set_progress(_FIRST_SHOWN)
	var tween: Tween = create_tween().set_ignore_time_scale()
	tween.tween_method(_set_progress, _FIRST_SHOWN, 1.0, _SWEEP_TIME).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_come_apart)


func _come_apart() -> void:
	var tween: Tween = create_tween()
	tween.tween_interval(_HOLD_TIME)
	tween.tween_method(_set_progress, 1.0, 2.1, _FADE_TIME)
	tween.tween_callback(queue_free)


func _set_progress(value: float) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("progress", value)
