class_name DentMarks
extends Node3D
## The dents in the player's barrier, each on the side the blow came from. They
## shine once there are enough for a launch. Made by RecoilRule. Visual only.

const _REACH: Vector3 = Vector3(0.92, 0.0, 0.92)
const _DIM: float = 0.35
const _GLOW_SPEED: float = 9.0

var player: PlayerController

var _marks: Array[MeshInstance3D] = []
var _dim: ShaderMaterial = ForceLook.glow(_DIM)
var _bright: ShaderMaterial = ForceLook.glow(1.0)
var _age: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.13
	ring.outer_radius = 0.21
	ring.rings = 18
	ring.ring_segments = 6
	for n in RecoilRule.MOST_DENTS:
		var mark: MeshInstance3D = ForceLook.make_visual(ring, _dim)
		mark.visible = false
		add_child(mark)
		_marks.append(mark)


func show_dents(ways: PackedVector3Array, may_launch: bool) -> void:
	var is_ready: bool = may_launch and ways.size() >= RecoilRule.LEAST_DENTS
	for n in _marks.size():
		_marks[n].visible = n < ways.size()
		if n >= ways.size():
			continue
		_marks[n].material_override = _bright if is_ready else _dim
		# Two blows from one side leave their dents one over the other.
		var height: float = 1.45 - 0.42 * (n % 3)
		var out: Vector3 = ways[n].rotated(Vector3.UP, 0.35 * (n - 2))
		_marks[n].global_transform = Transform3D(MeshPieces.basis_along(out), player.global_position + out * _REACH + Vector3.UP * height)


func _process(delta: float) -> void:
	_age += delta
	_bright.set_shader_parameter("power", 0.8 + 0.25 * sin(_age * _GLOW_SPEED))
