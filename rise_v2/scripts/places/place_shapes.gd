class_name PlaceShapes
extends RefCounted
## The outlines of the places. Each has its own, so that the player knows
## from 60 meters away what stands there, even without its beam of light.

## Where the chimney ends, from its foot.
const CHIMNEY_TOP: Vector3 = Vector3(0.75, 10.4, 0.0)


## The shrine: tall stones that lean outward like a crown.
static func make_crown(count: int, radius: float) -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	for n in count:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / count)
		var height: float = 8.6 - 2.4 * (n % 2) + 0.5 * sin(n * 2.1)
		var foot: Vector3 = out * radius
		blocks.add_curve(
			[foot - Vector3.UP, foot + out * 0.7 + Vector3.UP * height * 0.62, foot + out * 2.0 + Vector3.UP * height] as Array[Vector3],
			[0.85, 0.62, 0.06] as Array[float], 5)
	return blocks.make()


## The grave: a giant sword with its point in the ground.
static func make_sword() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_box(Vector3(0.0, 3.0, 0.0), Vector3(1.15, 7.0, 0.26))
	blocks.add_box(Vector3(0.0, 6.7, 0.0), Vector3(3.8, 0.55, 0.6))
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * 1.95, 6.45, 0.0), Vector3(0.5, 0.9, 0.55))
	blocks.add_box(Vector3(0.0, 7.9, 0.0), Vector3(0.42, 2.0, 0.42))
	blocks.add_box(Vector3(0.0, 9.1, 0.0), Vector3(0.95, 0.95, 0.5), Basis(Vector3.BACK, PI * 0.25))
	return blocks.make()


## The line of light along its blade.
static func make_sword_line() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_box(Vector3(0.0, 3.2, 0.0), Vector3(0.16, 5.6, 0.32))
	return blocks.make()


## The altar: two horns that curve toward each other.
static func make_horns() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	for side: float in [-1.0, 1.0]:
		blocks.add_curve(
			[Vector3(side * 2.2, -0.5, 0.0), Vector3(side * 3.6, 3.0, 0.0), Vector3(side * 3.9, 6.2, 0.0), Vector3(side * 3.0, 9.0, 0.0), Vector3(side * 1.4, 10.8, 0.0)] as Array[Vector3],
			[1.05, 0.85, 0.62, 0.38, 0.05] as Array[float], 7)
	return blocks.make()


## The forge: a hearth with a tall chimney that is not straight.
static func make_chimney() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_box(Vector3(0.0, 1.3, 0.0), Vector3(3.6, 3.4, 3.0))
	blocks.add_box(Vector3(0.0, 3.2, 0.0), Vector3(2.7, 1.0, 2.3), Basis(Vector3.BACK, 0.04))
	blocks.add_box(Vector3(-0.15, 5.0, 0.0), Vector3(1.8, 3.2, 1.7), Basis(Vector3.BACK, 0.09))
	blocks.add_box(Vector3(0.1, 7.7, 0.0), Vector3(1.55, 2.8, 1.5), Basis(Vector3.BACK, -0.17))
	blocks.add_box(Vector3(0.6, 9.6, 0.0), Vector3(1.4, 1.6, 1.35), Basis(Vector3.BACK, -0.05))
	blocks.add_box(Vector3(0.7, 10.2, 0.0), Vector3(1.8, 0.35, 1.75), Basis(Vector3.BACK, -0.05))
	return blocks.make()


## The Heart Tree: a thick trunk that opens into a wide crown.
static func make_broad_tree() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_curve([Vector3(0.0, -0.6, 0.0), Vector3(-0.3, 2.2, 0.0), Vector3(0.2, 5.4, 0.1)] as Array[Vector3], [1.9, 1.15, 1.0] as Array[float], 8)
	for n in 6:
		var root: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 6.0 + 0.4)
		blocks.add_limb(root * 0.9 + Vector3.UP * 1.0, root * 4.0 + Vector3.DOWN * 0.4, 0.62, 0.15, 5)
	for tip in get_branch_tips():
		var knee: Vector3 = Vector3(tip.x * 0.5, 7.4, tip.z * 0.5)
		blocks.add_curve([Vector3(0.2, 4.9, 0.1), knee, tip] as Array[Vector3], [0.72, 0.46, 0.14] as Array[float], 6)
	return blocks.make()


static func get_branch_tips() -> Array[Vector3]:
	var tips: Array[Vector3] = [Vector3(0.4, 12.6, 0.3)]
	for n in 6:
		tips.append(Vector3(6.2, 9.2 + 1.5 * absf(sin(n * 1.9)), 0.0).rotated(Vector3.UP, TAU * n / 6.0))
	return tips
