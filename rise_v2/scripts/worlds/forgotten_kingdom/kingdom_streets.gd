class_name KingdomStreets
extends RefCounted
## What stands between the pieces: the kings along the avenue, the lamps that
## lead to the palace, trees and bushes, traps in the streets, boulders on the
## slopes, and the steps of the grand stair.
##
##   KingdomStreets.build(world)

const _KINGS: Array[float] = [22.0, 2.0, -16.0, -34.0]
const _KING_SIDE: float = 11.5
const _LAMPS_EVERY: float = 12.0
const _TREES: int = 80
const _BUSHES: int = 150
## As wide as a patch of ForestTrees and ForestBushes.
const _SQUARE: float = 40.0
const _TRAPS: int = 7
const _BOULDERS: int = 4


static func build(world: ForgottenKingdom) -> void:
	_add_kings(world)
	_add_lamps(world)
	_add_grand_steps(world)
	_add_traps(world)
	_add_growth(world)
	for at in world.scatter(_BOULDERS, 30.0, 2.2, func(place: Vector2) -> bool: return place.y > 30.0 and place.y < 92.0):
		world.add_boulder(at)
		world.claim(at, 2.5)
	for kind: KingdomProps.Kind in [KingdomProps.Kind.URN, KingdomProps.Kind.CRATE, KingdomProps.Kind.MUSHROOM]:
		for at in world.scatter(18, 9.0, 1.0):
			world.props.add_heap(kind, at, 3, 1.1, world.dice)


static func _add_kings(world: ForgottenKingdom) -> void:
	for n in _KINGS.size():
		for side: float in [-1.0, 1.0]:
			# One in five has fallen long ago.
			if world.dice.randf() < 0.2:
				TopplingTower.raise_column(world, Vector2(side * _KING_SIDE, _KINGS[n]), 4.0, 1.9)
				continue
			TopplingTower.raise_king(world, Vector2(side * _KING_SIDE, _KINGS[n]), 9.0, side * PI * 0.5)


## Warm light on both sides of the way to the palace.
static func _add_lamps(world: ForgottenKingdom) -> void:
	var z: float = 84.0
	var side: float = 1.0
	while z > -52.0:
		var out: float = 8.6
		world.props.add(KingdomProps.Kind.LAMP, Vector2(side * out, z), PI * (0.5 + side * 0.5))
		z -= _LAMPS_EVERY * 0.5
		side = -side


## Steps on both sides of the smooth middle of the grand stair.
static func _add_grand_steps(world: ForgottenKingdom) -> void:
	var step: BoxMesh = BoxMesh.new()
	step.size = Vector3(3.0, 0.7, 0.86)
	var places: Array[Transform3D] = []
	for n in 58:
		var z: float = 90.0 - n * 1.05
		if z < 67.5 and z > 57.0:
			continue
		for side: float in [-1.0, 1.0]:
			if world.dice.randf() < 0.88:
				places.append(Transform3D(Basis(Vector3.UP, world.dice.randf_range(-0.03, 0.03)), world.on_ground(Vector2(side * 5.8, z)) + Vector3.DOWN * 0.24))
	world.add_batch(step, KingdomLook.get_firm_stone(), places)


static func _add_traps(world: ForgottenKingdom) -> void:
	var spots: Array = []
	for z: float in [-1.5, -28.5]:
		for x: float in [-81.5, -38.0, 38.0, 81.5]:
			spots.append(Vector3(x, z, 0.0))
	for x: float in [-81.5, 81.5, -55.5, 55.5]:
		spots.append(Vector3(x, -56.0, PI * 0.5))
	var count: int = 0
	for spot: Vector3 in world.shuffled(spots):
		var at: Vector2 = Vector2(spot.x, spot.y)
		if count == _TRAPS or not world.is_free(at, 2.0) or world.shape.get_grade(at) > 0.16:
			continue
		TrapLanePiece.add_spikes(world, at, spot.z, Vector2(4.5, 4.5))
		world.claim(at, 3.5)
		count += 1


## Each square of the city has one kind of tree and one kind of bush. It looks
## like groves, and it draws a third as many batches.
static func _add_growth(world: ForgottenKingdom) -> void:
	var trees: ForestTrees = ForestTrees.new()
	trees.ground = world.ground
	for at in world.scatter(_TREES, 5.0, 1.0):
		trees.places.append(pick_tree(at, world.dice.randf_range(0.62, 1.25)))
		world.claim(at, 1.0)
	world.add(trees, "Trees")
	var bushes: ForestBushes = ForestBushes.new()
	bushes.ground = world.ground
	for at in world.scatter(_BUSHES, 3.0, 0.4):
		bushes.places.append(Vector3(at.x, world.dice.randf_range(0.7, 1.4), at.y))
		bushes.kinds.append(_get_luck(at) % 3)
	world.add(bushes, "Bushes")


## An entry for ForestTrees. The kind of a tree depends on where it stands, so
## it is moved by a few centimeters until it is the kind of its square.
static func pick_tree(at: Vector2, size: float) -> Vector3:
	var kind: int = _get_luck(at) % 4
	var place: Vector3 = Vector3(at.x, size, at.y)
	for n in 40:
		if TreeShapes.kind_at(place) == kind:
			break
		place.x = at.x + 0.02 * n
	return place


## A number for the square of the forest's batches that a place is in.
static func _get_luck(at: Vector2) -> int:
	return absi(floori(at.x / _SQUARE) * 7 + floori(at.y / _SQUARE) * 11)
