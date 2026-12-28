class_name EmberLand
extends RefCounted
## The land of the Ember Realm: a high shelf in the south, a hill of cinders,
## lava rivers between the plates, and three slide lines over them. EmberRealm
## calls the parts in order. Change this file to move a river or a hill.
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
## The slide lines: places with their height as y. A slide needs a drop of 0.15
## for each meter to keep its speed. Every line ends with room to run out.
const CLIFF_RUN: Array[Vector3] = [Vector3(-22, 15, 97), Vector3(-42, 8.6, 92), Vector3(-47, 9.3, 91), Vector3(-51, 6.9, 89.5), Vector3(-58, 7.4, 87),
	Vector3(-80, 4.0, 70), Vector3(-89, 2.9, 58), Vector3(-91, 3.7, 52), Vector3(-92, 2.6, 39), Vector3(-90, 0.7, 14)]
## The first one, straight down from the arrival. A flat top would hide the
## lava below, so it begins right at the edge of the shelf.
const FIRST_RUN: Array[Vector3] = [Vector3(0, 15, 95), Vector3(0, 6.2, 73), Vector3(0, 6.9, 69.5), Vector3(0, 4.4, 62), Vector3(0, 0.8, 46)]
const STAR_RUN: Array[Vector3] = [Vector3(78, 15.4, -14), Vector3(67, 8.4, -32), Vector3(64.5, 9.0, -38), Vector3(57, 6.0, -52), Vector3(43, 3.4, -62), Vector3(26, 1.8, -71)]
## The hardest one: two leaps over the lava sea, to the great chest.
const SEA_LEAP: Array[Vector3] = [Vector3(86, 16, 0), Vector3(96, 9.0, 18), Vector3(98.5, 9.7, 24), Vector3(102.5, 6.4, 34), Vector3(104, 4.7, 44), Vector3(104, 5.5, 50.5)]
const ISLE: Vector3 = Vector3(101.0, 2.8, 69.0)
const LINE_HALF: float = 3.6
const _LINE_EDGE: float = 7.0

var side: float = 1.0
var shape: WorldShape

var _is_kept: PackedByteArray = PackedByteArray()


func _init(world_shape: WorldShape, mirror: float) -> void:
	shape = world_shape
	side = mirror
	_is_kept.resize(shape.heights.size())


func at(place: Vector2) -> Vector2:
	return Vector2(place.x * side, place.y)


func at_line(points: Array[Vector3]) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for point in points:
		result.append(Vector3(point.x * side, point.y, point.z))
	return result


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
	shape.fill_line(at(Vector2(102.5, 37.0)), at(Vector2(104.0, 47.0)), 5.0)
	shape.fill_disc(at(Vector2(ISLE.x, ISLE.z)), 10.5)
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
	for line: Array[Vector3] in [FIRST_RUN, CLIFF_RUN, STAR_RUN, SEA_LEAP]:
		_lay(at_line(line))
	_keep(at(Vector2(ISLE.x, ISLE.z)), at(Vector2(ISLE.x, ISLE.z)), 5.0)
	shape.level(at(Vector2(ISLE.x, ISLE.z)), 5.5, 3.0, ISLE.y)
	_lower_banks()
	_raise_cliffs()


func _lay(line: Array[Vector3]) -> void:
	for n in line.size() - 1:
		shape.ramp(line[n], line[n + 1], LINE_HALF, _LINE_EDGE)
	for n in line.size() - 1:
		# Once more without the wide edges, so that the lips stay sharp.
		shape.ramp(line[n], line[n + 1], LINE_HALF, 1.0)
		_keep(Vector2(line[n].x, line[n].z), Vector2(line[n + 1].x, line[n + 1].z), LINE_HALF + 1.6)


func _keep(from: Vector2, to: Vector2, reach: float) -> void:
	for n in _is_kept.size():
		var place: Vector2 = shape.get_place(n)
		if absf(place.x - from.x) < 40.0 and place.distance_to(Geometry2D.get_closest_point_to_segment(place, from, to)) < reach:
			_is_kept[n] = 1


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
