class_name KingdomMason
extends RefCounted
## Builds the houses of the city around one spot: walls in two rows with
## windows and ivy, roofs that fall in, gables. All places are meters from the
## middle of the spot, and all luck comes from its dice.
##
##   var mason: KingdomMason = KingdomMason.new(world, spot)
##   mason.add_house(Vector2.ZERO, Vector2i(3, 2), {"storeys": 2, "roof": 0.7})
##
## A house is as wide and as deep as so many STEPs. The higher row rests on
## the lower one, and a roof rests on the walls below it.

## The length of one piece of a wall.
const STEP: float = 4.5
const LOW: float = 3.6
const HIGH: float = 3.3
const THICK: float = 1.2
## How deep walls reach into the ground.
const _FOOT: float = 0.4
const _ROOF_PART: int = 2

## Force that breaks what is built from now on, and its stone. Cracks in a wall
## mean that it can break, so what holds has KingdomLook.get_firm_stone().
var force: float = 14.0
var stone: Material = KingdomLook.get_stone()
## The share of walls with ivy.
var ivy: float = 0.28

var _world: WorldFloor
var _spot: WorldPiece.Spot


func _init(world: WorldFloor, spot: WorldPiece.Spot) -> void:
	_world = world
	_spot = spot


## One piece of a wall. `turn` 0 lies along x, 1 along z.
func add_wall(x: float, z: float, turn: int, kind: KingdomShapes.Wall, height: float = LOW, above: float = -_FOOT, length: float = STEP) -> KingdomWall:
	var size: Vector3 = Vector3(length, height, THICK)
	if above > 0.0:
		size.z = THICK * 0.86
	else:
		size.y += _FOOT
	var side: int = 0
	if _spot.dice.randf() < ivy:
		side = 1 - 2 * _spot.dice.randi_range(0, 1)
	var piece: KingdomWall = add_part(KingdomShapes.get_wall(kind, size, side, stone), size, x, z, turn * PI * 0.5, above)
	return piece


## Anything that breaks, from a mesh with materials of its own.
func add_part(mesh: Mesh, size: Vector3, x: float, z: float, turn: float, above: float) -> KingdomWall:
	var piece: KingdomWall = KingdomWall.new()
	piece.size = size
	piece.whole_mesh = mesh
	piece.above = above
	piece.material = ForestLook.get_rock()
	piece.break_force = force
	piece.dust_color = Color(0.84, 0.74, 0.58)
	_world.put(_world.add(piece, "Wall"), _spot.out(x, z), _spot.yaw + turn, above)
	return piece


## Four walls. `options`: "storeys" 1 or 2, "ruin" from 0 to 1, "roof" the
## chance that each part of the roof is still there, "doors" the sides with a
## door (0 front, 1 right, 2 back, 3 left).
func add_house(at: Vector2, size: Vector2i, options: Dictionary = {}) -> void:
	var ruin: float = options.get("ruin", 0.25)
	var doors: Array = options.get("doors", [0])
	var tops: Array[KingdomWall] = []
	for side in 4:
		var count: int = size.x
		if side % 2 == 1:
			count = size.y
		var door: int = -1
		if side in doors:
			door = _spot.dice.randi_range(0, count - 1)
		for n in count:
			if n != door:
				_raise(at + _get_place(side, n, count, size), side % 2, options.get("storeys", 1), ruin, tops)
	if options.get("roof", 0.0) > 0.0 and not tops.is_empty():
		_add_roof(at, size, options, tops)


## The middle of piece `n` of a side, from the middle of the house.
func _get_place(side: int, n: int, count: int, size: Vector2i) -> Vector2:
	var along: float = (n + 0.5 - count * 0.5) * STEP
	match side:
		0:
			return Vector2(along, -size.y * STEP * 0.5)
		1:
			return Vector2(size.x * STEP * 0.5, along)
		2:
			return Vector2(along, size.y * STEP * 0.5)
	return Vector2(-size.x * STEP * 0.5, along)


func _raise(at: Vector2, turn: int, storeys: int, ruin: float, tops: Array[KingdomWall]) -> void:
	var dice: RandomNumberGenerator = _spot.dice
	if dice.randf() < ruin * 0.5:
		return
	if dice.randf() < ruin:
		add_wall(at.x, at.y, turn, KingdomShapes.Wall.BROKEN, LOW * [0.55, 0.75, 0.9][dice.randi_range(0, 2)])
		return
	var kind: KingdomShapes.Wall = KingdomShapes.Wall.PLAIN
	if dice.randf() < 0.5:
		kind = KingdomShapes.Wall.WINDOW
	var foot: KingdomWall = add_wall(at.x, at.y, turn, kind)
	if storeys < 2:
		tops.append(foot)
		return
	var top: KingdomShapes.Wall = KingdomShapes.Wall.TOP_WINDOW
	if dice.randf() < ruin * 1.3:
		top = KingdomShapes.Wall.TOP_BROKEN
	var upper: KingdomWall = add_wall(at.x, at.y, turn, top, HIGH, LOW)
	upper.rest_on(foot)
	if top == KingdomShapes.Wall.TOP_WINDOW:
		tops.append(upper)


## Two slopes in parts of two steps, and a gable at each end. NavGrid has to
## see the rooms, so nothing up there is solid.
func _add_roof(at: Vector2, size: Vector2i, options: Dictionary, tops: Array[KingdomWall]) -> void:
	var height: float = LOW
	if options.get("storeys", 1) > 1:
		height += HIGH
	var half: float = size.y * STEP * 0.5
	var rise: float = half * 0.82
	var parts: int = maxi(ceili(float(size.x) / _ROOF_PART), 1)
	var wide: float = size.x * STEP / parts
	for part in parts:
		for side: float in [-1.0, 1.0]:
			if _spot.dice.randf() > options["roof"]:
				continue
			var x: float = at.x + (part + 0.5) * wide - size.x * STEP * 0.5
			var slope: Vector3 = Vector3(wide + 0.1, rise, half + 0.7)
			var roof: KingdomWall = add_part(KingdomShapes.get_roof(slope, _spot.dice.randi_range(0, 3)), slope, x, at.y + side * (half + 0.7) * 0.5, PI * (0.5 - side * 0.5), height)
			roof.material = KingdomLook.get_roof()
			_hang(roof, tops, wide * 0.5 + 1.0)
	for end: float in [-1.0, 1.0]:
		var gable: Vector3 = Vector3(size.y * STEP, rise, 0.9)
		if _spot.dice.randf() < options["roof"]:
			_hang(add_part(KingdomShapes.get_gable(gable), gable, at.x + end * size.x * STEP * 0.5, at.y, PI * 0.5, height), tops, 3.0)


## Lets something fall when a wall below it goes. With no wall there it has
## already fallen.
func _hang(part: KingdomWall, tops: Array[KingdomWall], reach: float) -> void:
	part.collision_layer = 0
	var count: int = 0
	for wall in tops:
		var gap: Vector3 = wall.position - part.position
		if Vector2(gap.x, gap.z).length() < reach + part.size.z * 0.5:
			part.rest_on(wall)
			count += 1
	if count == 0:
		part.free()
