class_name BoneShapes
extends RefCounted
## Small bones and earth built from primitive shapes, for effects only:
## what flies when the dead fall, what sticks out of a grave, and what
## breaks through the floor. The player's dead are black bone with green light.

const BONE: Color = Color("2c3634")
const OLD_BONE: Color = Color("171d1d")
const EARTH: Color = Color("4a3626")


static func add_skull(pieces: MeshPieces, center: Vector3, size: float) -> void:
	pieces.ball(center + Vector3(0.0, 0.03, 0.02) * size, Vector3(0.125, 0.125, 0.145) * size, BONE)
	pieces.box(center + Vector3(0.0, -0.08, -0.05) * size, Vector3(0.15, 0.09, 0.13) * size, BONE)
	for side: float in [-1.0, 1.0]:
		pieces.box(center + Vector3(0.052 * side, 0.02, -0.115) * size, Vector3(0.062, 0.062, 0.04) * size, Color(0.04, 0.02, 0.05))


static func make_bone() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	pieces.bone(Vector3(0.0, -0.17, 0.0), Vector3(0.0, 0.17, 0.0), 0.03, BONE)
	return pieces.commit()


static func make_rib() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	pieces.rod(Vector3(-0.15, 0.0, 0.0), Vector3(0.0, 0.07, 0.0), 0.02, BONE)
	pieces.rod(Vector3(0.0, 0.07, 0.0), Vector3(0.15, 0.0, 0.0), 0.02, BONE)
	return pieces.commit()


static func make_skull() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	add_skull(pieces, Vector3.ZERO, 1.05)
	return pieces.commit()


static func make_clod() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	pieces.box(Vector3.ZERO, Vector3(0.12, 0.09, 0.1), EARTH, Vector3(0.3, 0.5, 0.2))
	return pieces.commit()


## One metre tall, from the floor to its point.
static func make_spear() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	pieces.rod(Vector3(0.0, -0.1, 0.0), Vector3(0.03, 0.5, 0.0), 0.13, OLD_BONE, 0.085)
	pieces.rod(Vector3(0.03, 0.5, 0.0), Vector3(0.0, 1.0, 0.0), 0.085, BONE, 0.0)
	pieces.rod(Vector3(0.02, 0.3, 0.0), Vector3(0.24, 0.55, 0.05), 0.05, BONE, 0.0)
	return pieces.commit()


## A forearm, a palm and bent fingers, one metre tall.
static func make_hand() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	pieces.bone(Vector3(-0.045, -0.1, 0.0), Vector3(-0.035, 0.6, 0.0), 0.035, OLD_BONE)
	pieces.bone(Vector3(0.045, -0.1, 0.0), Vector3(0.035, 0.6, 0.0), 0.03, OLD_BONE)
	pieces.box(Vector3(0.0, 0.68, 0.0), Vector3(0.2, 0.14, 0.06), BONE)
	for n in 4:
		var x: float = -0.085 + 0.057 * n
		pieces.rod(Vector3(x, 0.74, 0.0), Vector3(x * 1.5, 0.9, -0.03), 0.02, BONE)
		pieces.rod(Vector3(x * 1.5, 0.9, -0.03), Vector3(x * 1.6, 0.98, -0.13), 0.018, BONE, 0.006)
	pieces.rod(Vector3(0.1, 0.66, 0.0), Vector3(0.21, 0.8, -0.06), 0.022, BONE, 0.008)
	return pieces.commit()
