class_name KingdomLand
extends RefCounted
## The big shape of the Forgotten Kingdom, the same in every run: a rim in the
## south, a terrace below it, the city, the palace court in the north and the
## stair that sinks below it. Also the three ways down from the rim: the grand
## stair, the aqueduct in the east and the raised road in the west.
##
## A generator can keep this file and deal other pieces onto it, or replace it
## and keep the pieces.

## Heights of the levels.
const RIM: float = 21.0
const TERRACE: float = 12.0
const CITY: float = 3.2
const COURT: float = 6.5
const STAIR_FOOT: float = 0.5
## The rim's edge and the terrace, along z: place and height.
const _PROFILE: Array[Vector2] = [Vector2(86.0, RIM), Vector2(67.0, TERRACE), Vector2(47.0, TERRACE), Vector2(28.0, CITY)]

const STAIR_TOP: float = -90.0
const STAIR_END: float = -106.0
const STAIR_HALF: float = 6.0
## Half the width of the street around the palace court.
const COURT_RADIUS: float = 20.0

## The first run: down the grand stair, over the lip of the terrace, and over
## the hole in the avenue.
const _GRAND: Array[Vector3] = [Vector3(0, 21, 87), Vector3(0, 13.2, 69), Vector3(0, 13.5, 66)]
const _GRAND_LOW: Array[Vector3] = [Vector3(0, 11.4, 58.5), Vector3(0, 10.4, 49.5), Vector3(0, 3.4, 28)]
## The raised road. After its second and fifth point the ground drops.
const ROAD: Array[Vector3] = [
	Vector3(-34, 21, 90), Vector3(-42, 14.6, 69), Vector3(-43.5, 15.0, 66), Vector3(-46.0, 13.4, 58.5), Vector3(-49.5, 10.6, 37.5),
	Vector3(-49.5, 10.9, 34.5), Vector3(-48.3, 8.7, 27), Vector3(-46.5, 6.0, 6), Vector3(-46.5, 6.5, 3), Vector3(-46.5, 4.4, -5), Vector3(-45, 3.3, -16)]
const _ROAD_GAPS: Array[int] = [2, 5, 8]
const _ROAD_HALF: float = 4.0


static func shape(land: WorldShape, luck: int) -> void:
	land.fill(func(at: Vector2) -> float: return _get_height(at.y + 4.0 * sin(at.x * 0.05 + luck)))
	land.roll(1.5, 44.0, luck)
	_smooth_ways(land)
	land.smooth(3)
	land.limit_grade()
	_sharpen_ways(land)
	_shape_court(land)


## The first path, for the claims of the plan.
static func get_avenue() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, 98), Vector2(0, 50), Vector2(0, 0), Vector2(0, -50)])


static func _get_height(z: float) -> float:
	if z >= _PROFILE[0].x:
		return _PROFILE[0].y
	for n in _PROFILE.size() - 1:
		if z >= _PROFILE[n + 1].x:
			return remap(z, _PROFILE[n + 1].x, _PROFILE[n].x, _PROFILE[n + 1].y, _PROFILE[n].y)
	return _PROFILE[-1].y


static func _smooth_ways(land: WorldShape) -> void:
	land.level(Vector2(0.0, 100.0), 15.0, 8.0, RIM)
	land.level_box(Vector2(0.0, -8.0), Vector2(24.0, 74.0), 5.0, CITY + 0.4)
	for n in ROAD.size() - 1:
		land.ramp(ROAD[n], ROAD[n + 1], _ROAD_HALF, 5.0)


## Lips have to stay sharp, so they come after everything was smoothed.
static func _sharpen_ways(land: WorldShape) -> void:
	_lay_way(land, ROAD, _ROAD_HALF, 1.6)
	for n in _ROAD_GAPS:
		_cut_gap(land, ROAD[n], ROAD[n + 1], _ROAD_HALF)
	for way: Array[Vector3] in [_GRAND, _GRAND_LOW]:
		_lay_way(land, way, 7.5, 3.0)
	_cut_gap(land, _GRAND[-1], _GRAND_LOW[0], 7.5)


## A way that runs from south to north through `points`. The ramps of
## WorldShape have round ends, so a short one would eat the end of the slope
## before it. This one is exact along its whole length.
static func _lay_way(land: WorldShape, points: Array[Vector3], half: float, edge: float) -> void:
	for row in WorldShape.POINTS:
		var z: float = row * WorldShape.CELL - WorldShape.HALF
		for n in points.size() - 1:
			if z > points[n].z or z <= points[n + 1].z and n < points.size() - 2 or z < points[n + 1].z:
				continue
			var middle: Vector3 = points[n].lerp(points[n + 1], inverse_lerp(points[n].z, points[n + 1].z, z))
			for column in WorldShape.POINTS:
				var aside: float = absf(column * WorldShape.CELL - WorldShape.HALF - middle.x) - half
				if aside < edge:
					var at: int = row * WorldShape.POINTS + column
					land.heights[at] = lerpf(middle.y, land.heights[at], smoothstep(0.0, edge, aside))


## A drop right after a lip, with a small rise before the landing. Who flies
## over it keeps the speed. Who rolls through it is slowed, not stopped.
static func _cut_gap(land: WorldShape, lip: Vector3, landing: Vector3, half: float) -> void:
	var low: float = landing.y - 0.9
	var way: Vector3 = (landing - lip).slide(Vector3.UP).normalized()
	var length: float = (landing - lip).slide(Vector3.UP).length()
	var first: Vector3 = lip + way * 2.0
	first.y = low
	var last: Vector3 = lip + way * maxf(length - 2.5, 2.5)
	last.y = low
	# Not round at its ends, or it would eat the lip.
	land.level_box(Vector2(first.x + last.x, first.z + last.z) * 0.5, Vector2(half * 2.0, first.distance_to(last)), 1.4, low, -Vector2(way.x, way.z).angle_to(Vector2(0.0, 1.0)))


static func _shape_court(land: WorldShape) -> void:
	land.level(Vector2(0.0, -70.0), COURT_RADIUS, 9.0, COURT)
	land.level_box(Vector2(0.0, -101.0), Vector2(40.0, 38.0), 9.0, COURT)
	land.ramp(Vector3(0.0, CITY + 0.4, -39.0), Vector3(0.0, COURT, -49.5), 9.0, 4.0)
	land.level_box(Vector2(0.0, (STAIR_TOP + STAIR_END) * 0.5), Vector2(STAIR_HALF * 2.0, STAIR_TOP - STAIR_END), 0.01, COURT)
	land.ramp(Vector3(0.0, COURT, STAIR_TOP), Vector3(0.0, STAIR_FOOT, STAIR_END), STAIR_HALF, 0.01)
	land.level_box(Vector2(0.0, -113.0), Vector2(STAIR_HALF * 2.0, 14.0), 0.01, STAIR_FOOT)
	land.dig(func(at: Vector2) -> bool: return absf(at.x) < 4.6 and at.y < -113.0)


static func paint(land: WorldShape) -> void:
	# The grand stair and the avenue, then the streets of the city.
	land.paint_line(WorldShape.PATH, Vector2(0.0, 100.0), Vector2(0.0, -46.0), 6.5, 9.5)
	land.paint_disc(WorldShape.PATH, Vector2(0.0, 101.0), 8.0, 12.5)
	for z: float in [25.5, -1.5, -28.5, -56.0]:
		land.paint_line(WorldShape.PATH, Vector2(-108.0, z), Vector2(108.0, z), 1.6, 4.0)
	for x: float in [-108.5, -81.5, -55.5, 55.5, 81.5, 108.5]:
		land.paint_line(WorldShape.PATH, Vector2(x, 60.0), Vector2(x, -108.0), 1.4, 3.8)
	for x: float in [-38.0, 38.0]:
		land.paint_line(WorldShape.PATH, Vector2(x, 34.0), Vector2(x, -52.0), 1.2, 3.2)
	for n in ROAD.size() - 1:
		land.paint_line(WorldShape.PATH, Vector2(ROAD[n].x, ROAD[n].z), Vector2(ROAD[n + 1].x, ROAD[n + 1].z), 2.2, 4.6)
	land.paint_disc(WorldShape.WORN, Vector2(0.0, -70.0), COURT_RADIUS - 5.0, COURT_RADIUS + 1.0)
	# The cold of the caves has cracked the last steps.
	land.paint_line(WorldShape.VEIN, Vector2(0.0, -106.0), Vector2(0.0, -113.0), 3.0, 7.0)
	land.paint_line(WorldShape.WORN, Vector2(0.0, -88.0), Vector2(0.0, -112.0), 9.0, 12.0)
