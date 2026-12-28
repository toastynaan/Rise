class_name OutlineView
extends Node3D
## The outlines that hang in the air where enemies were knocked out of the
## world. They flare just before their owner snaps back. One batch for all.
## Made by VanishingBlowRule. Visual only.

const _CAPACITY: int = 44
const _DEEP: Color = Color(0.3, 0.12, 0.62)
const _PALE: Color = Color(0.82, 0.6, 1.0)
const _FLARE_TIME: float = 0.35

var outlines: Outlines

var _bodies: BodyOverlay


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ghost: ShaderMaterial = SoulLook.ghost_material()
	ghost.set_shader_parameter("deep", _DEEP)
	ghost.set_shader_parameter("pale", _PALE)
	ghost.set_shader_parameter("body", 0.07)
	ghost.set_shader_parameter("outline", 0.9)
	ghost.set_shader_parameter("fray", Vector2(-0.4, 0.1))
	ghost.set_shader_parameter("arm_swing", 0.8)
	ghost.set_shader_parameter("leg_swing", 0.4)
	_bodies = BodyOverlay.make(self, MannequinSpec.ALL_PARTS, ghost, _CAPACITY)


func _process(_delta: float) -> void:
	_bodies.begin()
	for n in outlines.all.size():
		var outline: Outlines.Outline = outlines.all[n]
		var flare: float = clampf(1.0 - outline.wait / _FLARE_TIME, 0.0, 1.0)
		var size: float = outline.size * (1.0 + 0.12 * flare)
		var shape: Basis = Basis(Vector3.UP, outline.yaw) * Basis.from_scale(Vector3.ONE * size)
		_bodies.add(outline.body, Transform3D(shape, outline.place), Color(fmod(n * 0.37, 1.0), 0.62 + 0.38 * flare, n * 1.7, 0.0))
	_bodies.finish()
