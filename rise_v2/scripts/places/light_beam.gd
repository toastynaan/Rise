class_name LightBeam
extends MeshInstance3D
## A thin pillar of light over a place, so that it can be seen above the
## trees from far away.

const _HEIGHT: float = 60.0
const _RADIUS: float = 0.7

var _material: ShaderMaterial = ShaderMaterial.new()


static func make(color: Color) -> LightBeam:
	var beam: LightBeam = LightBeam.new()
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = _RADIUS
	shape.bottom_radius = _RADIUS
	shape.height = _HEIGHT
	shape.radial_segments = 12
	shape.cap_top = false
	shape.cap_bottom = false
	beam.mesh = shape
	beam.position.y = _HEIGHT * 0.5
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam._material.shader = preload("res://shaders/light_beam.gdshader")
	beam._material.set_shader_parameter("beam_color", color)
	beam.material_override = beam._material
	return beam


## 0 is invisible and 1 is full.
func set_strength(share: float) -> void:
	_material.set_shader_parameter("strength", share)


func fade_out() -> void:
	var tween: Tween = create_tween()
	tween.tween_method(set_strength, 1.0, 0.0, 1.2)
	tween.tween_callback(hide)
