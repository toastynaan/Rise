class_name Aqueduct
extends RefCounted
## The broken aqueduct: the hardest slide line of the city. Its dry channel
## runs straight north from the rim, high over the streets, and three parts of
## it have fallen. At its end stands the old cistern with the great chest.
##
## The channel is real ground, so the swarm can follow. The arches on both
## sides are masonry before a wall of earth.
##
##   Aqueduct.shape_ground(shape)     while planning
##   Aqueduct.build(world)            when the ground is there

## Where it runs, and half the width of its channel.
const X: float = 46.5
const HALF: float = 3.0
## Its parts from south to north: z and height at both ends, and the height of
## the lip that ends it. What lies between them has fallen.
const PARTS: Array[Dictionary] = [
	{"from": Vector2(88.5, 21.0), "to": Vector2(69.0, 15.2), "lip": Vector2(66.0, 15.5)},
	{"from": Vector2(57.0, 13.9), "to": Vector2(36.0, 10.0), "lip": Vector2(33.0, 10.2)},
	{"from": Vector2(25.5, 9.0), "to": Vector2(7.5, 6.5), "lip": Vector2(7.5, 6.5)}]
## The cistern: its middle, half its width, and its height.
const CISTERN: Vector2 = Vector2(46.5, -7.5)
const CISTERN_HALF: float = 9.0
const CISTERN_TOP: float = 5.7

## Masonry stands this far out, and this far over the channel.
const _SKIN: float = 1.5
const _DEEP: float = 3.0
const _PARAPET: float = 0.55
const _ARCH: float = 6.0


static func shape_ground(shape: WorldShape) -> void:
	shape.level_box(Vector2(X, 5.0), Vector2(18.0, 44.0), 5.0, KingdomLand.CITY)
	for part in PARTS:
		var from: Vector2 = part["from"]
		var lip: Vector2 = part["lip"]
		# The skin takes the last cell at both ends.
		for z in range(roundi((lip.x + _SKIN) / 1.5), roundi((from.x - _SKIN) / 1.5) + 1):
			_set_row(shape, z * 1.5, get_height(part, z * 1.5))
	shape.level_box(CISTERN, Vector2.ONE * (CISTERN_HALF - _SKIN) * 2.0, 0.01, CISTERN_TOP)
	shape.paint_line(WorldShape.WORN, Vector2(X, 88.0), Vector2(X, 9.0), 3.2, 4.2)
	shape.paint_disc(WorldShape.WORN, CISTERN, 9.5, 11.0)


## The height of the channel at a place along it.
static func get_height(part: Dictionary, z: float) -> float:
	var from: Vector2 = part["from"]
	var to: Vector2 = part["to"]
	var lip: Vector2 = part["lip"]
	if z < to.x and lip.x < to.x:
		return remap(z, to.x, lip.x, to.y, lip.y)
	return remap(z, from.x, to.x, from.y, to.y)


static func build(world: WorldFloor) -> void:
	for part in PARTS:
		_build_part(world, part)
	_build_cistern(world)


static func _set_row(shape: WorldShape, z: float, height: float) -> void:
	for column in range(-2, 3):
		var x: int = roundi((X + column * 1.5 + WorldShape.HALF) / WorldShape.CELL)
		var row: int = roundi((z + WorldShape.HALF) / WorldShape.CELL)
		shape.heights[row * WorldShape.POINTS + x] = height


static func _build_part(world: WorldFloor, part: Dictionary) -> void:
	var from: Vector2 = part["from"]
	var to: Vector2 = part["to"]
	var lip: Vector2 = part["lip"]
	var blocks: MeshBlocks = MeshBlocks.new()
	for side: float in [-1.0, 1.0]:
		_add_run(world, blocks, side, from, to)
		if lip.x < to.x:
			_add_run(world, blocks, side, to, lip)
		_add_arches(world, blocks, part, side)
	# The broken ends. The first part begins in the rim.
	if from.x < 80.0:
		_add_end(world, blocks, from.x - _SKIN * 0.5, get_height(part, from.x - _SKIN))
	_add_end(world, blocks, lip.x + _SKIN * 0.5, get_height(part, lip.x + _SKIN))
	world.add_mesh(blocks.make(), KingdomLook.get_firm_stone(), Vector3.ZERO)


## The solid side of the channel, which slopes with it.
static func _add_run(world: WorldFloor, blocks: MeshBlocks, side: float, a: Vector2, b: Vector2) -> void:
	var length: float = a.distance_to(b)
	var slope: float = atan2(a.y - b.y, a.x - b.x)
	var middle: Vector3 = Vector3(X + side * (HALF + _DEEP * 0.25), 0.0, (a.x + b.x) * 0.5)
	middle.y = (a.y + b.y) * 0.5 + _PARAPET - 5.0
	var size: Vector3 = Vector3(_DEEP * 0.5, 10.0, length)
	_add_solid(world, middle, size, -slope)
	blocks.add_box(middle, size, Basis(Vector3.RIGHT, -slope))
	# A ledge on top of the arches.
	var ledge: Vector3 = middle + Vector3(side * 1.6, 4.35, 0.0)
	blocks.add_box(ledge, Vector3(1.9, 0.75, length), Basis(Vector3.RIGHT, -slope))


## Piers and round arches from the ground to the ledge.
static func _add_arches(world: WorldFloor, blocks: MeshBlocks, part: Dictionary, side: float) -> void:
	var first: float = part["lip"].x
	var last: float = minf(part["from"].x, 78.0)
	var count: int = maxi(roundi((last - first) / _ARCH), 1)
	var wide: float = (last - first) / count
	var x: float = X + side * (HALF + _DEEP * 0.72)
	for n in count + 1:
		var z: float = clampf(first + n * wide, first + 0.8, last - 0.8)
		var top: float = get_height(part, z) - 0.3
		var foot: float = world.shape.get_height(Vector2(X + side * 7.5, z)) - 1.0
		if top - foot > 1.6:
			blocks.add_box(Vector3(x, (top + foot) * 0.5, z), Vector3(1.6, top - foot, 1.6))
			blocks.add_box(Vector3(x, top - 2.2, z), Vector3(1.9, 0.35, 1.95))
			_add_solid(world, Vector3(x, (top + foot) * 0.5, z), Vector3(1.6, top - foot, 1.6), 0.0)
	for n in count:
		var z: float = first + (n + 0.5) * wide
		var spring: float = get_height(part, z) - 2.6
		if spring - world.shape.get_height(Vector2(x, z)) < 0.6:
			continue
		for stone in 7:
			var angle: float = PI * (stone + 0.5) / 7.0
			var reach: float = (wide - 1.4) * 0.5
			blocks.add_box(Vector3(x, spring + sin(angle) * 2.0, z + cos(angle) * reach), Vector3(1.4, reach * PI / 7.0 * 0.98, 0.85), Basis(Vector3.RIGHT, -angle))


## The masonry at a broken end. Its top lies as low as the channel behind it,
## or a slide would stop at its edge.
static func _add_end(world: WorldFloor, blocks: MeshBlocks, z: float, top: float) -> void:
	var size: Vector3 = Vector3(HALF * 2.0 + 0.1, 12.0, _SKIN)
	var middle: Vector3 = Vector3(X, top - 0.02 - size.y * 0.5, z)
	_add_solid(world, middle, size, 0.0)
	blocks.add_box(middle, size)


## A square of walls full of earth. The channel once poured into it.
static func _build_cistern(world: WorldFloor) -> void:
	var blocks: MeshBlocks = MeshBlocks.new()
	var reach: float = CISTERN_HALF - _SKIN * 0.5
	for side in 4:
		var out: Vector2 = Vector2.RIGHT.rotated(side * PI * 0.5) * reach
		var size: Vector3 = Vector3(_SKIN, 8.0, CISTERN_HALF * 2.0)
		if side % 2 == 1:
			size = Vector3(CISTERN_HALF * 2.0, 8.0, _SKIN)
		var middle: Vector3 = Vector3(CISTERN.x + out.x, CISTERN_TOP - 0.02 - size.y * 0.5, CISTERN.y + out.y)
		_add_solid(world, middle, size, 0.0)
		blocks.add_box(middle, size)
		blocks.add_box(middle + Vector3.UP * 3.6, Vector3(size.x + 0.5, 0.5, size.z + 0.5))
	for corner in 4:
		var out: Vector2 = Vector2(1.0, 1.0).rotated(corner * PI * 0.5) * (CISTERN_HALF - 1.2)
		if corner != 0 and corner != 3:
			TopplingTower.raise_column(world, CISTERN + out, 6.5, 1.3)
	world.add_mesh(blocks.make(), KingdomLook.get_firm_stone(), Vector3.ZERO)
	var arch: ChestArch = ChestArch.new()
	arch.is_great = true
	world.put(world.add(arch, "GreatArch"), CISTERN + Vector2(0.0, -4.0))
	world.add_chest(CISTERN + Vector2(0.0, -4.0))


static func _add_solid(world: WorldFloor, middle: Vector3, size: Vector3, tilt: float) -> void:
	var body: StaticBody3D = world.add_blocker(Vector2(middle.x, middle.z), size)
	body.position = middle
	(body.get_child(0) as Node3D).position = Vector3.ZERO
	body.rotation.x = tilt
