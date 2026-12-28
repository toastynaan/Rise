extends RefCounted
## Where everything in the forest stands. Used by tools/build_forest.gd.
## North is -Z. The map runs from -120 to 120 both ways. See RiverLine for
## the river, and tools/forest_lines.gd for the slide lines.
##
## The hills, the river, the paths, the rooms and the landmark are always
## the same. Which spot holds which place is dealt out at the start of each
## run by ForestDealer, over the spots below. There are about twice as many
## spots as places. A spot that gets nothing is just more forest.

const Lines: GDScript = preload("res://tools/forest_lines.gd")

const _VIEW_SHARE: float = 0.42
const _VIEW_WIDTH: float = 3.6

const ARRIVAL: Vector3 = Vector3(0.0, 0.0, 98.0)
const GROVE: Vector3 = Vector3(0.0, 0.0, -88.0)
const GROVE_RADIUS: float = 23.0
## What the player sees from everywhere: it stands behind the way down.
const LANDMARK: Vector3 = Vector3(0.0, 0.0, -114.0)

## Room for a shrine, a grave, a forge, an altar or a great tree.
const LARGE_SPOTS: Array[Vector3] = [
	Vector3(-60, 0, 66), Vector3(75, 0, 62), Vector3(-96, 0, 42), Vector3(103, 0, 76),
	Vector3(29, 0, 35), Vector3(-29, 0, 47),
	Vector3(-66, 0, -34), Vector3(45, 0, -27), Vector3(98, 0, -92), Vector3(-52, 0, -98),
	Vector3(26, 0, -46), Vector3(-30, 0, -14)]
const LARGE_WIDTH: float = 10.0
## Room for a chest.
const SMALL_SPOTS: Array[Vector3] = [
	Vector3(-21, 0, 71), Vector3(14, 0, 58), Vector3(17, 0, 75),
	Vector3(-80, 0, 80), Vector3(70, 0, 79), Vector3(60, 0, 8), Vector3(-72, 0, 14),
	Vector3(40, 0, -62), Vector3(-34, 0, -74), Vector3(68, 0, -36), Vector3(-90, 0, -14), Vector3(14, 0, -18)]
const SMALL_WIDTH: float = 4.5

## Rooms of rock. Each has a gate, and a weak wall on the other side. The
## third number is the way the gate faces, in quarter turns: 0 is east and 1
## is south.
const ROOMS: Array[Vector3] = [Vector3(-90, 0, -84), Vector3(87, 0, -54), Vector3(102, 0, 45), Vector3(-99, 0, 99)]
const ROOM_GATES: Array[int] = [1, 1, 2, 0]
const ROOM_RADIUS: float = 10.5

## Rock tables at the end of the Giant's Steps line. Going from one to the
## next takes the speed of a hill, then of a slide, then of a run: they are
## Lines.GAPS apart. The great chest stands on the last one.
const TABLE_SIZE: Vector3 = Vector3(7.0, 2.2, 7.0)
const _TABLE_WAYS: Array[Vector3] = [Vector3(0.985, 0, 0.17), Vector3(0.998, 0, 0.06), Vector3(0.94, 0, -0.34)]

## Loose boulders: on hilltops and beside the starts of the slide lines. The
## first one always stands there, the others are dealt.
const BOULDERS: Array[Vector3] = [
	Vector3(7.5, 0, 84),
	Vector3(-17, 0, 84), Vector3(-46, 0, 42), Vector3(20, 0, 85), Vector3(41, 0, 88), Vector3(-1, 0, -37),
	Vector3(-20, 0, -38), Vector3(66, 0, -80), Vector3(-100, 0, -33), Vector3(-88, 0, 48), Vector3(57, 0, 55),
	Vector3(36, 0, -38), Vector3(-58, 0, -92), Vector3(92, 0, 84)]
const BOULDER_WIDTH: float = 4.0

## Where the river can be crossed, along x. Middles of grid cells.
const BRIDGES: Array[float] = [-84.75, 90.75]
const TREE_CROSSING: float = -23.25
const ICE_CROSSING: float = 41.25

## Where parties of adventurers can come in.
const ENTRIES: Array[Vector3] = [
	Vector3(-107, 0, 70), Vector3(110, 0, 20), Vector3(-45, 0, 109), Vector3(62, 0, 110),
	Vector3(-108, 0, -20), Vector3(108, 0, -20), Vector3(-108, 0, -108), Vector3(108, 0, -70),
	Vector3(-108, 0, 27), Vector3(80, 0, -110)]

const ENTRY_WIDTH: float = 4.0

## Worn paths, each a list of points. They pass by the spots and never end
## at one, because a spot may be empty.
const PATHS: Array = [
	# The first path. It runs down the hill to the leap over the river.
	[Vector3(0, 0, 98), Vector3(0, 0, 86), Vector3(-4, 0, 70), Vector3(-5, 0, 58), Vector3(-2, 0, 33), Vector3(1, 0, 16)],
	# On the other side, up the ridge and down to the Warden.
	[Vector3(1, 0, -2), Vector3(3, 0, -14), Vector3(0, 0, -26), Vector3(-9, 0, -37), Vector3(-6, 0, -50), Vector3(0, 0, -65), Vector3(0, 0, -88)],
	# Around the ridge, for those who do not climb.
	[Vector3(3, 0, -14), Vector3(16, 0, -30), Vector3(14, 0, -50), Vector3(0, 0, -62)],
	# Along the south bank, from bridge to bridge.
	[Vector3(-85, 0, 14), Vector3(-72, 0, 5), Vector3(-50, 0, 12), Vector3(-23, 0, 14), Vector3(1, 0, 18), Vector3(26, 0, 21), Vector3(41, 0, 24), Vector3(63, 0, 29), Vector3(91, 0, 20)],
	# The west: from the hill past the first shrine spot to the bridge.
	[Vector3(-5, 0, 60), Vector3(-26, 0, 62), Vector3(-44, 0, 76), Vector3(-62, 0, 80), Vector3(-80, 0, 64), Vector3(-82, 0, 40), Vector3(-85, 0, 14)],
	[Vector3(-62, 0, 80), Vector3(-72, 0, 94), Vector3(-86, 0, 99)],
	[Vector3(-85, 0, -14), Vector3(-80, 0, -26), Vector3(-80, 0, -48), Vector3(-57, 0, -55), Vector3(-24, 0, -60), Vector3(0, 0, -62)],
	[Vector3(-80, 0, -48), Vector3(-90, 0, -62), Vector3(-90, 0, -72)],
	[Vector3(-44, 0, -58), Vector3(-42, 0, -80), Vector3(-38, 0, -92)],
	# The east: from the hill over the shoulder to the bridge.
	[Vector3(12, 0, 95), Vector3(28, 0, 92), Vector3(40, 0, 79), Vector3(51, 0, 64), Vector3(55, 0, 45), Vector3(63, 0, 29)],
	[Vector3(51, 0, 66), Vector3(64, 0, 68), Vector3(80, 0, 71), Vector3(88, 0, 58), Vector3(85, 0, 46), Vector3(89, 0, 45)],
	[Vector3(91, 0, -8), Vector3(84, 0, -22), Vector3(87, 0, -40)],
	[Vector3(84, 0, -22), Vector3(60, 0, -20), Vector3(41, 0, -12), Vector3(3, 0, -14)],
	[Vector3(84, 0, -22), Vector3(66, 0, -46), Vector3(50, 0, -52), Vector3(35, 0, -62), Vector3(12, 0, -58)],
	[Vector3(60, 0, -52), Vector3(68, 0, -72), Vector3(82, 0, -88)],
]


## The middles of the rock tables.
static func get_tables() -> Array[Vector3]:
	var tables: Array[Vector3] = []
	var from: Vector3 = Lines.get_lips(Lines.LINES[-1])[0].slide(Vector3.UP)
	# From the lip to the edge of the first, then from edge to edge.
	var edges: float = TABLE_SIZE.x * 0.5
	for n in _TABLE_WAYS.size():
		from += _TABLE_WAYS[n].normalized() * (Lines.GAPS[["hill", "slide", "run"][n]] + edges)
		tables.append(from)
		edges = TABLE_SIZE.x
	return tables


## Every open space: its middle and how wide it is kept level.
static func get_clearings() -> Array[Vector4]:
	var result: Array[Vector4] = get_fixed_clearings()
	for place in LARGE_SPOTS:
		_add(result, place, LARGE_WIDTH)
	for place in SMALL_SPOTS:
		_add(result, place, SMALL_WIDTH)
	for place in ENTRIES:
		_add(result, place, ENTRY_WIDTH)
	return result


## Those that are open in every run.
static func get_fixed_clearings() -> Array[Vector4]:
	var result: Array[Vector4] = []
	# The crossings come first: they have to be at the height of the banks.
	for x: float in BRIDGES + [TREE_CROSSING, ICE_CROSSING]:
		_add(result, Vector3(x, 0.0, RiverLine.get_middle(x)), 11.0)
	_add(result, ARRIVAL, 13.0)
	_add(result, GROVE, GROVE_RADIUS + 3.0)
	for place in ROOMS:
		_add(result, place, ROOM_RADIUS + 3.0)
	for place in get_tables():
		_add(result, place, 7.0)
	return result


## Where the ground must not roll, and how wide: the arrival, the Warden's
## bowl, and the rock tables, whose gaps only work at their own height.
static func get_calm_places() -> Array[Vector4]:
	var result: Array[Vector4] = []
	_add(result, ARRIVAL, 11.0)
	_add(result, GROVE, GROVE_RADIUS + 3.0)
	for place in get_tables():
		_add(result, place, 9.0)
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
	var views: Array[Vector3] = [ARRIVAL]
	views.append_array(LARGE_SPOTS)
	views.append_array(SMALL_SPOTS)
	for point: Vector3 in PATHS[0]:
		views.append(point)
	return views


static func _add(result: Array[Vector4], place: Vector3, width: float) -> void:
	result.append(Vector4(place.x, place.y, place.z, width))
