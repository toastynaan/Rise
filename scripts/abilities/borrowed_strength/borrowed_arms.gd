class_name BorrowedArms
extends Node3D
## The strengths the player holds: ghost arms around their own, bigger and in
## another colour for each kind of enemy. The oldest is the innermost pair.
## Made by BorrowedStrengthRule. Visual only.

const _MOST: int = 3
const _STEP: float = 0.16
## The middle of the shoulders. The arms grow from there.
const _SHOULDERS: Vector3 = Vector3(0.0, 1.45, 0.0)

var player: PlayerController

var _pairs: Array[MeshInstance3D] = []
var _held: Array[int] = []
var _time: float = 0.0


func show_held(held: Array[int]) -> void:
	_held = held.duplicate()
	for n in _pairs.size():
		_pairs[n].visible = n < _held.size()
		if n < _held.size():
			var look: ShaderMaterial = _pairs[n].material_override
			look.set_shader_parameter("pale", BorrowedBlow.COLORS[_held[n]])
			look.set_shader_parameter("deep", BorrowedBlow.COLORS[_held[n]].darkened(0.45))


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mesh: ArrayMesh = MannequinMesh.build([MannequinSpec.Part.ARM_LEFT, MannequinSpec.Part.ARM_RIGHT])
	for n in _MOST:
		var look: ShaderMaterial = KiLook.ghost(0.45)
		look.set_shader_parameter("arm_swing", 0.7)
		var pair: MeshInstance3D = SoulLook.show(mesh, look)
		pair.visible = false
		add_child(pair)
		_pairs.append(pair)


func _process(delta: float) -> void:
	if _held.is_empty():
		return
	_time += delta
	global_transform = (player.get_node("VisualRoot") as Node3D).get_global_transform_interpolated()
	for n in mini(_held.size(), _pairs.size()):
		var size: float = BorrowedBlow.SIZES[_held[n]] + n * _STEP
		var thick: Vector3 = Vector3(size * 1.1, size, size * 1.1)
		_pairs[n].transform = Transform3D(Basis.from_scale(thick), _SHOULDERS - _SHOULDERS * thick)
		(_pairs[n].material_override as ShaderMaterial).set_shader_parameter("single_walk", _time * 5.0 + n)
