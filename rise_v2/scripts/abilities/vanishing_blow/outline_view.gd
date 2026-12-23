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

var _batch: MultiMesh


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
	_batch = PooledBatch.add_to(self, MannequinMesh.build(MannequinSpec.ALL_PARTS), ghost, _CAPACITY, false)


func _process(_delta: float) -> void:
	var shown: int = mini(outlines.all.size(), _CAPACITY)
	for n in shown:
		var outline: Outlines.Outline = outlines.all[n]
		var flare: float = clampf(1.0 - outline.wait / _FLARE_TIME, 0.0, 1.0)
		var size: float = outline.size * (1.0 + 0.12 * flare)
		var shape: Basis = Basis(Vector3.UP, outline.yaw) * Basis.from_scale(Vector3.ONE * size)
		_batch.set_instance_transform(n, Transform3D(shape, outline.place))
		_batch.set_instance_custom_data(n, Color(fmod(n * 0.37, 1.0), 0.62 + 0.38 * flare, n * 1.7, 0.0))
	_batch.visible_instance_count = shown
