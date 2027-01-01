class_name EmberLand
extends RefCounted
## The land of the Ember Realm: a high shelf in the south, a hill of cinders,
## and lava rivers between the plates, with the slide lines of EmberLines laid
## over them. EmberRealm calls the parts in order. Change this file to move a river or a hill.
##
## All places are given for one hand. `side` is 1 or -1 and mirrors the world,
## which is the cheapest way to make two worlds out of one.

const SHELF: float = 15.0
const HILL: Vector3 = Vector3(82.0, 16.0, -8.0)
const RIVER_HALF: float = 4.5
const MOAT_HALF: float = 3.2
## The lava rivers, from the cliffs to the sea.
const _RIVERS: Array[Array] = [
	[Vector2(-120, 46), Vector2(-92, 45), Vector2(-62, 31), Vector2(-30, 33), Vector2(0, 30), Vector2(30, 34), Vector2(60, 28), Vector2(86, 33)],
	[Vector2(-120, -36), Vector2(-84, -45), Vector2(-44, -38), Vector2(-6, -48), Vector2(30, -42), Vector2(58, -46), Vector2(90, -54), Vector2(120, -50)]]
## Two arms around the fortress.
const _MOATS: Array[Array] = [
	[Vector2(-30, 33), Vector2(-39, 16), Vector2(-38, -8), Vector2(-44, -38)],
	[Vector2(30, 34), Vector2(40, 16), Vector2(37, -10), Vector2(30, -42)]]
## Ways across that never break, from bank to bank.
const _FORDS: Array[Array] = [
	[Vector2(-60, 21), Vector2(-60, 41)], [Vector2(60, 18), Vector2(60, 38)], [Vector2(-4, -39), Vector2(-4, -57)],
	[Vector2(88, -44), Vector2(88, -63)], [Vector2(-30, 6), Vector2(-48, 6)]]
## The rock in the sea with the great chest on it.
const ISLE: Vector3 = Vector3(101.5, 2.8, 68.0)

var side: float = 1.0
var shape: WorldShape

var _is_kept: PackedByteArray = PackedByteArray()


func _init(world_shape: WorldShape, mirror: float) -> void:
	shape = world_shape
	side = mirror
	_is_kept.resize(shape.heights.size())


func at(place: Vector2) -> Vector2:
	return Vector2(place.x * side, place.y)


func add_hills(luck: int) -> void:
	shape.roll(2.4, 44.0, luck)
	shape.raise(Vector2(0.0, 105.0), 11.0, 47.0, SHELF, Vector2(1.5, 1.0))
	shape.raise(at(Vector2(HILL.x, HILL.z)), 7.0, 36.0, HILL.y)
	shape.smooth(3)


func dig() -> void:
	for river in _RIVERS:
		shape.dig_line(_turn(river), RIVER_HALF)
	for moat in _MOATS:
		shape.dig_line(_turn(moat), MOAT_HALF)
	# The sea takes a bite out of the land, with two rocks left in it.
	shape.dig(func(place: Vector2) -> bool:
		var x: float = place.x * side
		return Vector2((x - 113.0) / 31.0, (place.y - 57.0) / 34.0).length() < 1.0 or x > 114.0 or place.y < -115.5)
	shape.fill_line(at(Vector2(102.0, 38.0)), at(Vector2(103.4, 46.5)), 5.0)
	shape.fill_disc(at(Vector2(ISLE.x, ISLE.z)), 9.0)
	# The rivers are narrow where a slide line leaps over them.
	shape.fill_line(at(Vector2(58.0, -50.0)), at(Vector2(56.0, -54.0)), 3.6)
	shape.fill_line(at(Vector2(-92.0, 39.0)), at(Vector2(-91.5, 42.0)), 3.6)
	for ford in _FORDS:
		var way: PackedVector2Array = _turn(ford)
		shape.fill_line(way[0], way[1], 4.4)
	for liquid: Array in _RIVERS + _MOATS:
		var bed: PackedVector2Array = _turn(liquid)
		for n in bed.size() - 1:
			shape.paint_line(WorldShape.WORN, bed[n], bed[n + 1], RIVER_HALF + 1.2, RIVER_HALF + 4.0)


## After the pieces have shaped their ground. Makes everything walkable, lays
## the slide lines, brings the banks down to the lava and raises the cliffs.
func finish() -> void:
	shape.limit_grade()
	for line in EmberLines.ALL:
		EmberLines.lay(shape, line, side, _is_kept)
	var isle: Vector2 = at(Vector2(ISLE.x, ISLE.z))
	for n in _is_kept.size():
		if shape.get_place(n).distance_to(isle) < 5.0:
			_is_kept[n] = 1
	shape.level(isle, 5.5, 3.0, ISLE.y)
	_lower_banks()
	_raise_cliffs()


## Near lava the land is low, so that the lava is seen and lights it. Only the
## slide lines keep their height, and jut out over it.
func _lower_banks() -> void:
	var away: PackedFloat32Array = _measure_banks()
	for n in away.size():
		if _is_kept[n] == 0:
			shape.heights[n] = clampf(shape.heights[n], 0.35, 0.45 + 0.5 * maxf(away[n] - 1.5, 0.0))


## How far every point is from the lava, in meters.
func _measure_banks() -> PackedFloat32Array:
	var away: PackedFloat32Array = PackedFloat32Array()
	var points: int = WorldShape.POINTS
	away.resize(points * points)
	for n in away.size():
		if shape.pits[n] == 0:
			away[n] = 99.0
	var straight: float = WorldShape.CELL
	var slanted: float = WorldShape.CELL * 1.414
	for z in range(1, points):
		for x in range(1, points - 1):
			var n: int = z * points + x
			away[n] = minf(away[n], minf(minf(away[n - 1], away[n - points]) + straight, minf(away[n - points - 1], away[n - points + 1]) + slanted))
	for z in range(points - 2, -1, -1):
		for x in range(points - 2, 0, -1):
			var n: int = z * points + x
			away[n] = minf(away[n], minf(minf(away[n + 1], away[n + points]) + straight, minf(away[n + points + 1], away[n + points - 1]) + slanted))
	return away


## The west and the south end in cliffs. Lava falls out of them where the
## rivers begin.
func _raise_cliffs() -> void:
	for n in shape.heights.size():
		if shape.pits[n] == 1:
			continue
		var place: Vector2 = shape.get_place(n)
		var gap: float = minf(place.x * side + 114.0, 114.0 - place.y)
		if gap < 0.0:
			shape.heights[n] += minf(-gap * 2.4, 12.0)


func _turn(points: Array) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		result.append(at(point))
	return result
