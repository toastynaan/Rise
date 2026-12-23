class_name BladeArc
extends MeshInstance3D
## One sweep of a blade: a thin arc that races round and fades.
##
## Made in code with BladeArc.spawn(). It frees itself when done.
## Visual only. Removing it changes nothing about gameplay.

const ARC_SHADER: Shader = preload("res://shaders/blade_arc.gdshader")
const _SWEEP_TIME: float = 0.12
const _FADE_TIME: float = 0.12

static var _quad: PlaneMesh


## Shows an arc around `center`. It bulges toward `forward` and lies in the
## plane that `forward` and `side` span, so a `side` of UP is a chop.
static func spawn(level: Node, center: Vector3, forward: Vector3, side: Vector3, radius: float, sweep: float = 2.6) -> BladeArc:
	var arc: BladeArc = BladeArc.new()
	level.add_child(arc)
	arc._play(center, forward.normalized(), side.normalized(), radius, sweep)
	return arc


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
	# Wide sweeps stay as thin as small ones.
	material.set_shader_parameter("thickness", clampf(0.09 / radius, 0.012, 0.045))
	material_override = material
	var tween: Tween = create_tween()
	tween.tween_method(_set_progress, 0.1, 1.0, _SWEEP_TIME)
	tween.tween_method(_set_progress, 1.0, 1.75, _FADE_TIME)
	tween.tween_callback(queue_free)


func _set_progress(value: float) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("progress", value)
