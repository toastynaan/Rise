class_name WraithShroud
extends Node3D
## The pale shroud around a Wraith Leech, with a tail that drags behind it.
## Added to the body of a Leech, which lies along its own Y axis. Visual only.

const _TAILS: int = 3

static var _look: ShaderMaterial


func _ready() -> void:
	if _look == null:
		_look = SoulLook.ghost_material(true)
		_look.set_shader_parameter("body", 0.3)
		_look.set_shader_parameter("outline", 0.7)
		_look.set_shader_parameter("fray", Vector2(-9.0, -8.0))
	for n in _TAILS:
		var veil: MeshInstance3D = SoulLook.show(SoulLook.wisp(), _look)
		# The nose of a wisp is at -Z. The head of a leech is at +Y.
		veil.rotation = Vector3(PI * 0.5, n * TAU / _TAILS, 0.0)
		veil.position = Vector3(cos(n * TAU / _TAILS), 0.0, sin(n * TAU / _TAILS)) * 0.09 + Vector3.UP * (0.3 - n * 0.2)
		veil.scale = Vector3(1.5, 1.5, 1.9 - 0.3 * n)
		add_child(veil)
