class_name WaterRope
extends RefCounted
## Ropes of water. They are the strands of the Blood school with the paint of water.
## See BloodStrand and BloodTail for how to use them. Visual only.
##
##   var rope: BloodStrand = WaterRope.make(0.12)          through points you give it
##   add_child(WaterRope.tail(0.12, 2.0))                  behind something that flies

const _SHADER: Shader = preload("res://schools/water/shared/rope.gdshader")

static var _looks: Dictionary = {}


static func make(wide: float, is_dark: bool = false) -> BloodStrand:
	var rope: BloodStrand = BloodStrand.make(wide)
	rope.material_override = _get_look(is_dark, 5.0)
	return rope


static func tail(wide: float, length: float, is_dark: bool = false) -> BloodTail:
	var rope: BloodTail = BloodTail.pull(wide, length)
	rope.material_override = _get_look(is_dark, 0.5)
	return rope


static func _get_look(is_dark: bool, pace: float) -> ShaderMaterial:
	var key: Vector2 = Vector2(float(is_dark), pace)
	if not _looks.has(key):
		var look: ShaderMaterial = ShaderMaterial.new()
		look.shader = _SHADER
		look.set_shader_parameter("dark", float(is_dark))
		look.set_shader_parameter("pace", pace)
		_looks[key] = look
	return _looks[key]
