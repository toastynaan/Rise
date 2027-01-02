class_name SoulRope
extends RefCounted
## Tails of soul fire. They are the strands of the Blood school with the paint of
## Necromancy. See BloodTail for how to use them. Visual only.
##
##   add_child(SoulRope.tail(0.1, 1.8))       behind something that flies
##   tail.let_go()                            before what it follows is freed

const _SHADER: Shader = preload("res://schools/necromancy/shared/soul_rope.gdshader")

static var _look: ShaderMaterial


static func tail(wide: float, length: float) -> BloodTail:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = _SHADER
		_look.set_shader_parameter("pace", 1.2)
	var rope: BloodTail = BloodTail.pull(wide, length)
	rope.material_override = _look
	return rope
