class_name KingdomWall
extends BreakPiece
## A piece of a building of the city. Its mesh brings its own materials, so
## the ivy on it falls with it. `material` is what its chunks are made of.
##
## With `hides` it is a weak wall with something behind it: gold light comes
## out of its cracks. That is the only sign of a hidden room.
##
## Made by KingdomMason.

const _SEAMS: int = 5

var hides: bool = false
## How high above the ground it begins.
var above: float = 0.0


func _build_chunk_meshes() -> void:
	super()
	if whole_mesh != null:
		_visual.material_override = null
	# The rows of stones run on from piece to piece.
	_visual.set_instance_shader_parameter("chunk_offset", Vector3.UP * above)
	if hides:
		_add_seams()


## Crooked lines of light on both faces, from one corner to the other.
func _add_seams() -> void:
	var blocks: MeshBlocks = MeshBlocks.new()
	for face: float in [-1.0, 1.0]:
		var at: Vector3 = Vector3(-size.x * 0.36, size.y * 0.78, face * size.z * 0.44)
		for n in _SEAMS:
			var to: Vector3 = Vector3(size.x * (-0.36 + 0.72 * (n + 1) / _SEAMS), size.y * (0.78 - 0.13 * (n + 1) + 0.17 * (n % 2)), at.z)
			blocks.add_limb(at, to, 0.075, 0.05, 4)
			if n % 2 == 0:
				blocks.add_limb(to, to + Vector3(0.35, -size.y * 0.16, 0.0), 0.05, 0.01, 4)
			at = to
	var seams: MeshInstance3D = MeshInstance3D.new()
	seams.mesh = blocks.make()
	seams.material_override = KingdomLook.get_seam()
	seams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(seams)
