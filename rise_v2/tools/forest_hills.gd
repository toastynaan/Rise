extends RefCounted
## Shapes the ground of the forest: where the hills are and how steep. Used
## by tools/build_forest.gd.
##
## Every clearing is level, at the height of the hill it stands on. The land
## by the river is level too, at 0. Along the slide lines the ground follows
## the line. What lies between is smoothed, and never steeper than
## MOST_GRADE, so the swarm and the player can always walk it.

const Layout: GDScript = preload("res://tools/forest_layout.gd")
const Lines: GDScript = preload("res://tools/forest_lines.gd")

## Meters up for each meter along. 0.55 is 29 degrees.
const MOST_GRADE: float = 0.55
const _POINTS: int = 161
const _CELL: float = 1.5
const _ROLL_HEIGHT: float = 1.3
const _SMOOTH_PASSES: int = 14
const _LIMIT_PASSES: int = 60
## The Warden's grove is a bowl: level up to here, then rising to its rim.
const _BOWL_FLOOR: float = 14.5
const _BOWL_RIM: float = 20.0
const _BOWL_HEIGHT: float = 2.4
const _BOWL_GROUND: float = 0.6
## The sides of a slide line rise a little, so that it holds the player.
const _LINE_SIDE: float = 0.5

## Each hill: where, how far along x and z it stretches, the radius of its
## top, the radius of its foot, and its height.
const HILLS: Array[Dictionary] = [
	# The high ground the player arrives on. The first path runs down it.
	{"at": Vector2(0.0, 106.0), "stretch": Vector2(1.9, 1.0), "top": 16.0, "foot": 50.0, "height": 14.4},
	{"at": Vector2(63.0, 54.0), "stretch": Vector2(1.0, 1.0), "top": 12.0, "foot": 38.0, "height": 8.5},
	{"at": Vector2(-54.0, 36.0), "stretch": Vector2(1.0, 1.0), "top": 5.0, "foot": 27.0, "height": 7.5},
	{"at": Vector2(-96.0, 44.0), "stretch": Vector2(1.0, 1.0), "top": 11.0, "foot": 31.0, "height": 5.5},
	{"at": Vector2(96.0, 96.0), "stretch": Vector2(1.0, 1.0), "top": 11.0, "foot": 30.0, "height": 5.0},
	# The ridge between the river and the deep grove.
	{"at": Vector2(-10.0, -36.0), "stretch": Vector2(1.9, 1.0), "top": 4.0, "foot": 26.0, "height": 8.5},
	{"at": Vector2(45.0, -27.0), "stretch": Vector2(1.0, 1.0), "top": 13.0, "foot": 29.0, "height": 4.5},
	{"at": Vector2(66.0, -90.0), "stretch": Vector2(1.0, 1.0), "top": 5.0, "foot": 29.0, "height": 8.0},
	{"at": Vector2(-52.0, -100.0), "stretch": Vector2(1.0, 1.0), "top": 4.0, "foot": 27.0, "height": 7.5},
	{"at": Vector2(-104.0, -42.0), "stretch": Vector2(1.0, 1.3), "top": 4.0, "foot": 26.0, "height": 7.0},
]


static func shape() -> GroundHeights:
	var ground: GroundHeights = GroundHeights.new()
	ground.cell = _CELL
	ground.points = _POINTS
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.03
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(_POINTS * _POINTS)
	for n in heights.size():
		heights[n] = _get_first_height(_get_place(n), noise)
	var is_fixed: PackedByteArray = PackedByteArray()
	is_fixed.resize(heights.size())
	_level_river(heights, is_fixed)
	ground.heights = heights
	_level_clearings(ground, heights, is_fixed)
	for line: Dictionary in Lines.LINES:
		_lay_line(line, heights, is_fixed)
	_shape_grove(heights, is_fixed)
	for n in _SMOOTH_PASSES:
		_smooth(heights, is_fixed)
	for n in _LIMIT_PASSES:
		_limit(heights, is_fixed)
	ground.heights = heights
	return ground


static func _get_place(n: int) -> Vector3:
	@warning_ignore("integer_division")
	return Vector3(n % _POINTS, 0.0, n / _POINTS) * _CELL - Vector3(1.0, 0.0, 1.0) * (_POINTS - 1) * _CELL * 0.5


static func _get_first_height(place: Vector3, noise: FastNoiseLite) -> float:
	var height: float = (noise.get_noise_2d(place.x, place.z) * 0.5 + 0.5) * _ROLL_HEIGHT
	for hill in HILLS:
		var gap: Vector2 = (Vector2(place.x, place.z) - hill["at"]) / hill["stretch"]
		height += hill["height"] * (1.0 - smoothstep(hill["top"], hill["foot"], gap.length()))
	var from_water: float = RiverLine.get_gap(place) - RiverLine.HALF_WIDTH
	return height * smoothstep(4.0, 15.0, from_water)


## Both banks are level, at 0. `is_fixed` is 1 for each point that may not
## move any more.
static func _level_river(heights: PackedFloat32Array, is_fixed: PackedByteArray) -> void:
	for n in heights.size():
		if RiverLine.is_in(_get_place(n), 4.0):
			heights[n] = 0.0
			is_fixed[n] = 1


## Every clearing is level, at the height its middle has.
static func _level_clearings(ground: GroundHeights, heights: PackedFloat32Array, is_fixed: PackedByteArray) -> void:
	for clearing: Vector4 in Layout.get_clearings():
		var level: float = ground.get_height(Vector3(clearing.x, 0.0, clearing.z))
		for n in _get_points_around(Vector3(clearing.x, 0.0, clearing.z), clearing.w):
			if is_fixed[n] == 0:
				heights[n] = level
				is_fixed[n] = 1


## The ground follows the line, and fades into the land on both sides.
static func _lay_line(line: Dictionary, heights: PackedFloat32Array, is_fixed: PackedByteArray) -> void:
	var track: PackedVector3Array = Lines.get_track(line)
	var nearest: Dictionary = {}
	for index in track.size():
		for n in _get_points_around(track[index], Lines.HALF_WIDTH + Lines.FADE):
			var gap: float = _get_place(n).distance_to(track[index].slide(Vector3.UP))
			if not nearest.has(n) or gap < nearest[n].x:
				nearest[n] = Vector2(gap, track[index].y)
	for n: int in nearest:
		var gap: float = nearest[n].x
		if RiverLine.is_in(_get_place(n), -1.5):
			continue
		var side: float = _LINE_SIDE * pow(clampf(gap / Lines.HALF_WIDTH, 0.0, 1.0), 2.0)
		if gap <= Lines.HALF_WIDTH:
			heights[n] = nearest[n].y + side
			is_fixed[n] = 1
		elif is_fixed[n] == 0:
			heights[n] = lerpf(nearest[n].y + side, heights[n], smoothstep(0.0, 1.0, (gap - Lines.HALF_WIDTH) / Lines.FADE))


## A bowl with a raised rim, open towards the south, where the way in is.
static func _shape_grove(heights: PackedFloat32Array, is_fixed: PackedByteArray) -> void:
	for n in _get_points_around(Layout.GROVE, Layout.GROVE_RADIUS + 3.0):
		var gap: Vector3 = _get_place(n) - Layout.GROVE
		var rise: float = smoothstep(_BOWL_FLOOR, _BOWL_RIM, gap.length())
		var door: float = smoothstep(4.0, 9.0, absf(gap.x))
		if gap.z < 0.0:
			door = 1.0
		heights[n] = _BOWL_GROUND + rise * lerpf(0.8, _BOWL_HEIGHT, door)
		is_fixed[n] = 1


## The numbers of all points within `reach` of a place.
static func _get_points_around(place: Vector3, reach: float) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	var middle: Vector2 = Vector2(place.x, place.z) / _CELL + Vector2.ONE * (_POINTS - 1) * 0.5
	var cells: float = reach / _CELL
	for z in range(maxi(ceili(middle.y - cells), 0), mini(floori(middle.y + cells), _POINTS - 1) + 1):
		for x in range(maxi(ceili(middle.x - cells), 0), mini(floori(middle.x + cells), _POINTS - 1) + 1):
			if Vector2(x, z).distance_squared_to(middle) <= cells * cells:
				found.append(z * _POINTS + x)
	return found


static func _smooth(heights: PackedFloat32Array, is_fixed: PackedByteArray) -> void:
	for z in range(1, _POINTS - 1):
		for n in range(z * _POINTS + 1, z * _POINTS + _POINTS - 1):
			if is_fixed[n] == 0:
				heights[n] = heights[n] * 0.5 + (heights[n - 1] + heights[n + 1] + heights[n - _POINTS] + heights[n + _POINTS]) * 0.125


static func _limit(heights: PackedFloat32Array, is_fixed: PackedByteArray) -> void:
	var most: float = MOST_GRADE * _CELL
	for z in range(1, _POINTS - 1):
		for n in range(z * _POINTS + 1, z * _POINTS + _POINTS - 1):
			if is_fixed[n] == 1:
				continue
			var low: float = maxf(maxf(heights[n - 1], heights[n + 1]), maxf(heights[n - _POINTS], heights[n + _POINTS])) - most
			var high: float = minf(minf(heights[n - 1], heights[n + 1]), minf(heights[n - _POINTS], heights[n + _POINTS])) + most
			if low > high:
				heights[n] = (low + high) * 0.5
			else:
				heights[n] = clampf(heights[n], low, high)
