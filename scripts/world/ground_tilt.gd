class_name GroundTilt
extends RefCounted
## Lays flat things on sloping ground: rings, puddles, warnings. On a floor
## without slopes it changes nothing.
##
##   GroundTilt.lay(self)


## Tilts a node that lies flat, so that it follows the ground under it.
static func lay(node: Node3D) -> void:
	node.global_basis = get_basis(node, node.global_position) * node.global_basis


## The turn from level ground to the ground at `place`.
static func get_basis(source: Node, place: Vector3) -> Basis:
	var horde: HordeSim = HordeSim.find(source)
	if horde == null or horde.nav.ground == null:
		return Basis.IDENTITY
	return Basis(Quaternion(Vector3.UP, horde.nav.ground.get_normal(place)))
