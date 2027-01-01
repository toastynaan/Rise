extends RefCounted
## The shape of the ground in the movement yard, and where its lines run.
## Used by tools/build_movement_yard.gd.
##
## The yard is a bowl with a rounded edge that rises, so a slide that runs
## wide is turned and not stopped. One lap, seen from above (north is -z):
##
##     bunch ──→ hop block ──→ third hill
##       ↑                         ↓
##     roller        trunks      long flat
##       ↑              ↘          ↓
##     gaps            kick walls  ↓
##       ↑             ledges      ↓
##     START  ←──────  climb  ←────┘
##
## Heights lie on a grid of CELL. Keep every edge on a multiple of it, or
## the gaps are not as wide as they say.

const CELL: float = 0.5
## Along one side. One less must divide by 4, because YardGround draws the
## ground in blocks of 4 x 4.
const POINTS: int = 285

## Half the size of the yard along x and z, and how round its corners are.
const HALF: Vector2 = Vector2(52.0, 70.5)
const CORNER: float = 26.0
const RIM_WIDTH: float = 10.0
const RIM_HEIGHT: float = 5.0
## Past the rim there is nothing to stand on.
const NOTHING: float = -25.0

## The first line runs north between these two x, from the start to the turn.
const LINE_WEST: float = -42.0
const LINE_EAST: float = -18.0
const START: Vector3 = Vector3(-30.0, 17.0, 54.5)
const TOP: float = 17.0
const TERRACE: float = 4.5
## The first slope: 12.5 m down over 40 m. As fast as the forest's first hill.
const SLOPE_FROM: float = 53.0
const SLOPE_TO: float = 13.0

## The gaps. Every one ends at FAR_EDGE. Each lane: its western edge, its
## eastern edge and the width of its gap.
const FAR_EDGE: float = 0.0
const LANES: Array[Vector3] = [Vector3(-42.0, -34.0, 5.0), Vector3(-34.0, -26.0, 9.0), Vector3(-26.0, -18.0, 12.0)]
const PIT_DEPTH: float = 1.3
## The way out of the pit is a ramp this long, right under the far edge.
const PIT_RAMP: float = 4.0

## The second slope, and the roller after it: up, over and down.
const SECOND_FROM: float = -5.0
const SECOND_TO: float = -17.0
const ROLLER: Vector3 = Vector3(-21.0, -27.0, -37.0)
const ROLLER_HEIGHT: float = 1.3

## The third hill: up toward the east, down toward the south.
const THIRD_HEIGHT: float = 4.0
const THIRD_UP: Vector2 = Vector2(12.0, 24.0)
const THIRD_DOWN: Vector2 = Vector2(-44.0, -32.0)

## The climb back to the start runs west, south of CLIMB_EDGE.
const CLIMB_FROM: float = 26.0
const CLIMB_EDGE: float = 51.0


static func shape() -> GroundHeights:
	var ground: GroundHeights = GroundHeights.new()
	ground.cell = CELL
	ground.points = POINTS
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(POINTS * POINTS)
	for n in heights.size():
		@warning_ignore("integer_division")
		var row: int = n / POINTS
		var middle: float = (POINTS - 1) * 0.5
		heights[n] = _get_height((n % POINTS - middle) * CELL, (row - middle) * CELL)
	ground.heights = heights
	return ground


## How high the climb is at `x`.
static func get_climb(x: float) -> float:
	return TOP * _ramp(CLIMB_FROM - x, CLIMB_FROM - LINE_EAST, 6.0)


static func _get_height(x: float, z: float) -> float:
	var inside: float = _get_rim_gap(x, z)
	if inside < 0.0:
		return NOTHING
	var height: float = _get_line(x, z)
	if x > LINE_EAST:
		height = _get_east(x, z)
	return height + RIM_HEIGHT * pow(1.0 - clampf(inside / RIM_WIDTH, 0.0, 1.0), 2.0)


## The first line: slope, gaps, slope, roller.
static func _get_line(x: float, z: float) -> float:
	if z >= SLOPE_TO:
		return TOP - (TOP - TERRACE) * _ramp(SLOPE_FROM - z, SLOPE_FROM - SLOPE_TO, 14.0)
	if z > FAR_EDGE:
		return TERRACE - _get_pit(x, z)
	if z > SECOND_TO:
		return TERRACE * (1.0 - _ramp(SECOND_FROM - z, SECOND_FROM - SECOND_TO, 5.0))
	return _get_roller(z)


static func _get_pit(x: float, z: float) -> float:
	var width: float = LANES[0].z
	for lane in LANES:
		if x > lane.x:
			width = lane.z
	if z >= FAR_EDGE + width:
		return 0.0
	return PIT_DEPTH * minf((z - FAR_EDGE) / PIT_RAMP, 1.0)


static func _get_roller(z: float) -> float:
	var up: float = _ramp(ROLLER.x - z, ROLLER.x - ROLLER.y, 3.0)
	var down: float = _ramp(ROLLER.y - z, ROLLER.y - ROLLER.z, 5.0)
	return ROLLER_HEIGHT * (up - down)


## Everything east of the first line.
static func _get_east(x: float, z: float) -> float:
	if z >= CLIMB_EDGE:
		return get_climb(x)
	var up: float = _ramp(x - THIRD_UP.x, THIRD_UP.y - THIRD_UP.x, 5.0)
	var down: float = _ramp(z - THIRD_DOWN.x, THIRD_DOWN.y - THIRD_DOWN.x, 5.0)
	# The roller runs out into the open ground instead of ending in a step.
	var fade: float = 1.0 - smoothstep(LINE_EAST, LINE_EAST + 6.0, x)
	return THIRD_HEIGHT * up * (1.0 - down) + _get_roller(z) * fade


## From 0 to 1 over `length`. It bends evenly over the first and the last
## `bend` meters and is straight in between, so the feet never lose it.
static func _ramp(along: float, length: float, bend: float) -> float:
	var t: float = clampf(along, 0.0, length)
	var steep: float = 1.0 / (length - bend)
	if t < bend:
		return steep * t * t / (2.0 * bend)
	if t > length - bend:
		return 1.0 - steep * (length - t) * (length - t) / (2.0 * bend)
	return steep * (t - bend * 0.5)


## Meters to the edge of the yard. Below 0 outside of it.
static func _get_rim_gap(x: float, z: float) -> float:
	var corner: Vector2 = Vector2(absf(x), absf(z)) - HALF + Vector2.ONE * CORNER
	var out: float = corner.max(Vector2.ZERO).length() + minf(maxf(corner.x, corner.y), 0.0)
	return CORNER - out
