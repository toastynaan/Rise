class_name TreeShapes
extends RefCounted
## The trees of the forest, built in code. There are four kinds, and each is
## made of wood and a crown. All of them stand on their origin and are HEIGHT
## meters tall, so a transform sizes them. Every mesh is made once.
##
## Crowns begin above the camera, so that there is light and room below them.

## Which kind a tree is depends on where it stands. See kind_at().
enum Kind {
	## Three thick branches and a wide, round crown.
	BROAD,
	## Slim, with two balls of leaves.
	ROUND,
	## Straight, with flat rows of leaves up to the top.
	TALL,
	## A crown like a flame.
	OVAL,
}

## How tall a tree of size 1 is, and how thick at its foot, in meters.
const HEIGHT: float = 13.0
const FOOT_RADIUS: float = 0.42
## The widest crown reaches this far from its trunk.
const WIDEST: float = 4.1
const _SIDES: int = 8
const _TOP_RADIUS: float = 0.08
const _STUMP_HEIGHT: float = 0.45
const _LEAF: float = 0.56
## How thick the leaves are, compared to the counts below.
const _FULLNESS: float = 1.7
## Far crowns have a few large leaves.
const _FAR_COUNT: float = 0.55
const _FAR_LEAF: float = 1.6

## For each kind, its clumps: where the middle is, how far it reaches, and
## how many leaves it has.
const _CLUMPS: Dictionary = {
	Kind.BROAD: [
		[Vector3(0.2, 9.9, 0.0), Vector3(2.7, 2.2, 2.7), 190],
		[Vector3(2.1, 8.0, 0.5), Vector3(1.9, 1.5, 1.8), 110], [Vector3(-1.9, 8.2, 1.0), Vector3(1.9, 1.5, 1.9), 110],
		[Vector3(-0.3, 8.0, -2.1), Vector3(2.0, 1.5, 1.8), 110], [Vector3(0.4, 11.6, 0.3), Vector3(1.7, 1.4, 1.7), 90],
		[Vector3(0.7, 7.7, 2.3), Vector3(1.5, 1.1, 1.4), 70]],
	Kind.ROUND: [
		[Vector3(0.1, 8.7, 0.0), Vector3(2.3, 2.3, 2.3), 190], [Vector3(-0.2, 11.2, 0.2), Vector3(1.6, 1.7, 1.6), 100],
		[Vector3(1.0, 7.0, -0.8), Vector3(1.2, 0.9, 1.2), 50]],
	Kind.TALL: [
		[Vector3(0.3, 5.7, 0.2), Vector3(2.6, 0.62, 2.4), 100], [Vector3(-0.4, 7.3, -0.2), Vector3(2.4, 0.66, 2.5), 96],
		[Vector3(0.3, 8.8, -0.1), Vector3(2.0, 0.66, 1.9), 80], [Vector3(-0.1, 10.2, 0.2), Vector3(1.6, 0.66, 1.6), 64],
		[Vector3(0.1, 11.5, 0.0), Vector3(1.15, 0.7, 1.15), 46], [Vector3(0.0, 12.7, 0.0), Vector3(0.6, 0.85, 0.6), 26]],
	Kind.OVAL: [
		[Vector3(0.0, 7.0, 0.0), Vector3(1.65, 2.2, 1.65), 130], [Vector3(0.1, 9.6, 0.0), Vector3(1.45, 2.2, 1.45), 110],
		[Vector3(0.0, 11.9, 0.0), Vector3(0.9, 1.6, 0.9), 54]]}

static var _made: Dictionary = {}


## The kind of the tree that stands at a place. Always the same for the same
## place, whichever other trees there are.
static func kind_at(place: Vector3) -> Kind:
	var luck: float = fposmod(sin(place.x * 12.9898 + place.z * 78.233) * 43758.5453, 1.0)
	if luck < 0.42:
		return Kind.BROAD
	if luck < 0.62:
		return Kind.ROUND
	if luck < 0.85:
		return Kind.TALL
	return Kind.OVAL


## A bare straight trunk, for logs and for the dead giant.
static func make_trunk() -> ArrayMesh:
	return _get_made("trunk", func() -> ArrayMesh:
		var blocks: MeshBlocks = MeshBlocks.new()
		blocks.add_drum(Vector3.ZERO, FOOT_RADIUS, _TOP_RADIUS, HEIGHT, _SIDES)
		return blocks.make())


static func make_stump() -> ArrayMesh:
	return _get_made("stump", func() -> ArrayMesh:
		var blocks: MeshBlocks = MeshBlocks.new()
		blocks.add_drum(Vector3.ZERO, FOOT_RADIUS * 1.35, FOOT_RADIUS * 0.95, _STUMP_HEIGHT, _SIDES)
		return blocks.make())


## The trunk of a standing tree, with its roots and branches.
static func make_wood(kind: Kind) -> ArrayMesh:
	return _get_made("wood%d" % kind, _build_wood.bind(kind))


static func make_crown(kind: Kind, is_far: bool = false) -> ArrayMesh:
	return _get_made("crown%d%s" % [kind, is_far], _build_crown.bind(kind, is_far))


## How far the crown reaches to the side at a height, for a tree of size 1.
static func get_reach(kind: Kind, height: float) -> float:
	var widest: float = 0.0
	for clump: Array in _CLUMPS[kind]:
		var up: float = absf(height - clump[0].y) / clump[1].y
		if up < 1.0:
			widest = maxf(widest, Vector2(clump[0].x, clump[0].z).length() + clump[1].x * sqrt(1.0 - up * up))
	return widest


static func _build_crown(kind: Kind, is_far: bool) -> ArrayMesh:
	var leaves: LeafShapes = LeafShapes.new(5.0, HEIGHT)
	for clump: Array in _CLUMPS[kind]:
		if is_far:
			leaves.add_clump(clump[0], clump[1], ceili(clump[2] * _FAR_COUNT), _LEAF * _FAR_LEAF)
		else:
			leaves.add_clump(clump[0], clump[1], ceili(clump[2] * _FULLNESS), _LEAF)
	return leaves.make()


static func _build_wood(kind: Kind) -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	for n in 4:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 4.0 + 0.5)
		blocks.add_limb(out * 0.12 + Vector3.UP * 0.75, out * 0.78 + Vector3.DOWN * 0.15, 0.24, 0.07, 5)
	match kind:
		Kind.BROAD:
			blocks.add_curve([Vector3.DOWN * 0.2, Vector3(0.12, 2.4, 0.05), Vector3(0.0, 4.6, 0.0)] as Array[Vector3], [FOOT_RADIUS * 1.1, 0.32, 0.30] as Array[float], _SIDES)
			for tip: Vector3 in [Vector3(1.9, 7.9, 0.5), Vector3(-1.7, 8.1, 0.9), Vector3(-0.2, 7.9, -1.9), Vector3(0.2, 9.8, 0.0)]:
				blocks.add_curve([Vector3(0.0, 4.4, 0.0), Vector3(tip.x * 0.55, 6.1, tip.z * 0.55), tip] as Array[Vector3], [0.24, 0.16, 0.08] as Array[float], 6)
		Kind.ROUND:
			blocks.add_curve([Vector3.DOWN * 0.2, Vector3(-0.16, 3.0, 0.08), Vector3(0.05, 6.4, 0.0), Vector3(0.0, 9.5, 0.0)] as Array[Vector3], [FOOT_RADIUS * 0.8, 0.22, 0.18, 0.08] as Array[float], _SIDES)
			blocks.add_limb(Vector3(-0.05, 4.8, 0.02), Vector3(0.95, 6.9, -0.75), 0.12, 0.06, 5)
		Kind.TALL:
			blocks.add_curve([Vector3.DOWN * 0.2, Vector3(0.05, 6.0, 0.0), Vector3(0.0, 12.6, 0.0)] as Array[Vector3], [FOOT_RADIUS * 0.85, 0.25, 0.07] as Array[float], _SIDES)
			for n in 5:
				var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, n * 2.2)
				var from: float = 4.2 + 1.3 * n
				blocks.add_limb(Vector3.UP * from, out * (1.9 - 0.25 * n) + Vector3.UP * (from + 0.75), 0.09, 0.04, 4)
		Kind.OVAL:
			blocks.add_curve([Vector3.DOWN * 0.2, Vector3(0.05, 5.0, 0.0), Vector3(0.0, 11.0, 0.0)] as Array[Vector3], [FOOT_RADIUS * 0.75, 0.22, 0.07] as Array[float], _SIDES)
	return blocks.make()


static func _get_made(key: String, build: Callable) -> ArrayMesh:
	if not _made.has(key):
		_made[key] = build.call()
	return _made[key]
