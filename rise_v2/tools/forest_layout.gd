extends RefCounted
## Where everything in the forest stands. Used by tools/build_forest.gd.
## North is -Z. The map runs from -120 to 120 both ways. See RiverLine for
## the river.

const _VIEW_SHARE: float = 0.42
const _VIEW_WIDTH: float = 3.6

const ARRIVAL: Vector3 = Vector3(0.0, 0.0, 98.0)
const GROVE: Vector3 = Vector3(0.0, 0.0, -88.0)
const GROVE_RADIUS: float = 23.0
## What the player sees from everywhere: it stands behind the way down.
const LANDMARK: Vector3 = Vector3(0.0, 0.0, -114.0)

const SHRINES: Array[Vector3] = [Vector3(-57.0, 0.0, 66.0), Vector3(63.0, 0.0, 54.0), Vector3(-66.0, 0.0, -36.0)]
const OPEN_GRAVE: Vector3 = Vector3(93.0, 0.0, 93.0)
const FORGE: Vector3 = Vector3(-96.0, 0.0, 42.0)
const HEART_TREE: Vector3 = Vector3(45.0, 0.0, -27.0)
const CHESTS: Array[Vector3] = [Vector3(-27.0, 0.0, 40.0), Vector3(36.0, 0.0, 84.0), Vector3(39.0, 0.0, -66.0), Vector3(-40.0, 0.0, -66.0)]

## Rooms of rock with one way in. The way in is south of the middle, except
## for those that open to the north.
const CRYPT: Vector3 = Vector3(-90.0, 0.0, -84.0)
const THORN_GLADE: Vector3 = Vector3(87.0, 0.0, -51.0)
const BOULDER_CAVE: Vector3 = Vector3(99.0, 0.0, 33.0)
const BLOOD_CAVE: Vector3 = Vector3(-99.0, 0.0, 99.0)
const ROOM_RADIUS: float = 10.5

## Where the river can be crossed, along x. Middles of grid cells.
const BRIDGES: Array[float] = [-84.75, 90.75]
const TREE_CROSSING: float = 0.75
const ICE_CROSSING: float = 41.25

## Where parties of adventurers come in.
const ENTRIES: Array[Vector3] = [Vector3(-105.0, 0.0, 72.0), Vector3(105.0, 0.0, 66.0), Vector3(-45.0, 0.0, 105.0), Vector3(54.0, 0.0, 108.0), Vector3(-105.0, 0.0, -24.0), Vector3(105.0, 0.0, -18.0)]

## Worn paths, each a list of points.
const PATHS: Array = [
	[Vector3(0, 0, 98), Vector3(-6, 0, 66), Vector3(0, 0, 40), Vector3(1, 0, 14)],
	[Vector3(1, 0, -4), Vector3(4, 0, -30), Vector3(-4, 0, -52), Vector3(0, 0, -88)],
	[Vector3(-6, 0, 66), Vector3(-30, 0, 72), Vector3(-57, 0, 66), Vector3(-80, 0, 50), Vector3(-96, 0, 42)],
	[Vector3(-80, 0, 50), Vector3(-86, 0, 24), Vector3(-85, 0, 0), Vector3(-78, 0, -18), Vector3(-66, 0, -36), Vector3(-40, 0, -58), Vector3(0, 0, -70)],
	[Vector3(-66, 0, -36), Vector3(-84, 0, -54), Vector3(-90, 0, -70)],
	[Vector3(0, 0, 90), Vector3(34, 0, 78), Vector3(63, 0, 54), Vector3(86, 0, 30), Vector3(91, 0, 6), Vector3(84, 0, -18), Vector3(87, 0, -38)],
	[Vector3(84, 0, -18), Vector3(60, 0, -46), Vector3(39, 0, -66), Vector3(0, 0, -72)],
	[Vector3(63, 0, 54), Vector3(80, 0, 78), Vector3(93, 0, 93)],
	[Vector3(0, 0, 40), Vector3(26, 0, 30), Vector3(41, 0, 20)],
	[Vector3(41, 0, 0), Vector3(45, 0, -27), Vector3(84, 0, -18)],
	[Vector3(-30, 0, 72), Vector3(-66, 0, 96), Vector3(-82, 0, 99)],
]


## Every open space: its middle and how wide it is kept free of trees.
static func get_clearings() -> Array[Vector4]:
	var result: Array[Vector4] = []
	_add(result, ARRIVAL, 15.0)
	_add(result, GROVE, GROVE_RADIUS + 3.0)
	for place in SHRINES:
		_add(result, place, 11.0)
	for place: Vector3 in [OPEN_GRAVE, FORGE]:
		_add(result, place, 9.0)
	_add(result, HEART_TREE, 13.0)
	for place in CHESTS:
		_add(result, place, 4.5)
	for place: Vector3 in [CRYPT, THORN_GLADE, BOULDER_CAVE, BLOOD_CAVE]:
		_add(result, place, ROOM_RADIUS + 3.0)
	for place in ENTRIES:
		_add(result, place, 4.0)
	for x: float in BRIDGES + [TREE_CROSSING, ICE_CROSSING]:
		_add(result, Vector3(x, 0.0, RiverLine.get_middle(x)), 12.0)
	return result


## True for a tree that would stand between an open place and the landmark.
## Far trees only hide its foot, so just the near part of each view is kept
## free. These gaps in the trees point the way.
static func hides_landmark(tree: Vector3) -> bool:
	for view in get_views():
		var way: Vector3 = LANDMARK - view
		var length: float = way.length()
		way /= length
		var gap: Vector3 = tree - view
		var along: float = gap.dot(way)
		if along > 0.0 and along < length * _VIEW_SHARE and (gap - way * along).length() < _VIEW_WIDTH + along * 0.04:
			return true
	return false


## The places from which the landmark has to be seen.
static func get_views() -> Array[Vector3]:
	var views: Array[Vector3] = [ARRIVAL, OPEN_GRAVE, FORGE, HEART_TREE]
	views.append_array(SHRINES)
	views.append_array(CHESTS)
	for point: Vector3 in PATHS[0]:
		views.append(point)
	return views


static func _add(result: Array[Vector4], place: Vector3, width: float) -> void:
	result.append(Vector4(place.x, place.y, place.z, width))
