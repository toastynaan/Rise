class_name VaultDoor
extends Node3D
## The vault door of the crypt, seen from behind: the player broke through it
## on the floor above. Moon-grey stone, the only thing here that is not burnt.
## The slab is cracked in two, and one half has fallen outwards.
##
## Stands on its origin and looks along -Z, away from the cliff behind it. Only
## for the eye: the edge of the world is behind it.

const _WIDE: float = 9.0
const _TALL: float = 12.0


func _ready() -> void:
	var frame: MeshBlocks = MeshBlocks.new()
	# Three frames, one inside the other.
	for n in 3:
		var out: float = _WIDE * 0.5 + 0.9 + n * 1.5
		var high: float = _TALL + n * 1.7
		var deep: float = 1.4 + n * 0.9
		for side: float in [-1.0, 1.0]:
			frame.add_box(Vector3(side * out, high * 0.5 - 1.0, n * 0.8), Vector3(1.5, high + 2.0, deep))
		frame.add_box(Vector3(0.0, high + 0.4, n * 0.8), Vector3(out * 2.0 + 1.5, 1.7, deep))
	for step in 2:
		frame.add_box(Vector3(0.0, 0.12 - step * 0.10, -1.6 - step * 1.6), Vector3(_WIDE + 4.0 + step * 3.0, 0.5, 1.7))
	_add(frame.make(), WorldLook.make_stone(EmberLook.CRYPT_STONE, 0.0, 1.0))

	var dark: MeshBlocks = MeshBlocks.new()
	dark.add_box(Vector3(0.0, _TALL * 0.5, 1.2), Vector3(_WIDE + 0.6, _TALL, 0.3))
	_add(dark.make(), _make_dark())

	var slab: MeshBlocks = MeshBlocks.new()
	# The half that still hangs, broken along a slant.
	slab.add_box(Vector3(-2.7, 4.6, 0.1), Vector3(3.6, 9.2, 0.9), Basis(Vector3.BACK, 0.03))
	slab.add_box(Vector3(-3.0, 10.4, 0.1), Vector3(2.9, 2.8, 0.9), Basis(Vector3.BACK, 0.05))
	slab.add_box(Vector3(-0.6, 2.2, 0.1), Vector3(1.4, 4.2, 0.9), Basis(Vector3.BACK, -0.20))
	# The half that lies in front of it, and what broke off.
	slab.add_box(Vector3(4.6, 1.4, -3.4), Vector3(3.6, 8.2, 0.9), Basis(Vector3.UP, -0.5) * Basis(Vector3.RIGHT, -1.25))
	slab.add_box(Vector3(6.9, 0.5, -1.4), Vector3(1.7, 1.2, 1.4), Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 0.3))
	slab.add_box(Vector3(2.0, 0.3, -2.4), Vector3(1.1, 0.8, 0.9), Basis(Vector3.UP, 0.4))
	_add(slab.make(), WorldLook.make_stone(EmberLook.CRYPT_STONE.darkened(0.18), 1.0, 0.0))

	var iron: MeshBlocks = MeshBlocks.new()
	for height: float in [2.4, 5.4, 8.4]:
		iron.add_box(Vector3(-2.7, height, -0.42), Vector3(3.7, 0.5, 0.2), Basis(Vector3.BACK, 0.03))
	iron.add_drum(Vector3(-1.4, 5.0, -0.7), 0.5, 0.5, 0.9, 7)
	_add(iron.make(), EmberLook.get_iron())


## Behind the door there is nothing to see but the dark of the crypt.
func _make_dark() -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.055, 0.075, 0.085)
	return material


func _add(mesh: Mesh, material: Material) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	add_child(node)
