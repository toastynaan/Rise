extends RefCounted
## Shapes the ground of the forest: where the hills are and how steep. Used
## by tools/build_forest.gd.
##
## Every clearing is level, at the height of the hill it stands on. The land
## by the river is level too, at 0. What lies between is smoothed, and never
## steeper than MOST_GRADE, so the swarm and the player can always walk it.

const Layout: GDScript = preload("res://tools/forest_layout.gd")

## Meters up for each meter along. 0.55 is 29 degrees.
const MOST_GRADE: float = 0.55
const _POINTS: int = 161
const _CELL: float = 1.5
const _ROLL_HEIGHT: float = 1.3
const _SMOOTH_PASSES: int = 14
const _LIMIT_PASSES: int = 70

## Each hill: where, how far along x and z it stretches, the radius of its
## top, the radius of its foot, and its height.
const HILLS: Array[Dictionary] = [
	# The high ground the player arrives on. The first path runs down it.
	{"at": Vector2(0.0, 106.0), "stretch": Vector2(1.9, 1.0), "top": 16.0, "foot": 50.0, "height": 13.0},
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
	ground.heights = heights
	var is_fixed: PackedByteArray = _level_clearings(ground)
	for n in _SMOOTH_PASSES:
		_smooth(ground.heights, is_fixed)
	for n in _LIMIT_PASSES:
		_limit(ground.heights, is_fixed)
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


## Makes every clearing and both banks level. Returns 1 for each point that
## may not move any more.
static func _level_clearings(ground: GroundHeights) -> PackedByteArray:
	var is_fixed: PackedByteArray = PackedByteArray()
	is_fixed.resize(ground.heights.size())
	var levels: Array[float] = []
	for clearing: Vector4 in Layout.get_clearings():
		levels.append(ground.get_height(Vector3(clearing.x, 0.0, clearing.z)))
	for n in ground.heights.size():
		var place: Vector3 = _get_place(n)
		if RiverLine.is_in(place, 4.0):
			ground.heights[n] = 0.0
			is_fixed[n] = 1
			continue
		for index in levels.size():
			var clearing: Vector4 = Layout.get_clearings()[index]
			if Vector2(place.x - clearing.x, place.z - clearing.z).length() <= clearing.w:
				ground.heights[n] = levels[index]
				is_fixed[n] = 1
				break
	return is_fixed


static func _smooth(heights: PackedFloat32Array, is_fixed: PackedByteArray) -> void:
	for n in heights.size():
		if is_fixed[n] == 1:
			continue
		var total: float = 0.0
		var around: PackedInt32Array = _get_around(n)
		for other in around:
			total += heights[other]
		heights[n] = lerpf(heights[n], total / around.size(), 0.5)


static func _limit(heights: PackedFloat32Array, is_fixed: PackedByteArray) -> void:
	var most: float = MOST_GRADE * _CELL
	for n in heights.size():
		if is_fixed[n] == 1:
			continue
		var low: float = -INF
		var high: float = INF
		for other in _get_around(n):
			low = maxf(low, heights[other] - most)
			high = minf(high, heights[other] + most)
		if low > high:
			heights[n] = (low + high) * 0.5
		else:
			heights[n] = clampf(heights[n], low, high)


static func _get_around(n: int) -> PackedInt32Array:
	var around: PackedInt32Array = PackedInt32Array()
	var x: int = n % _POINTS
	if x > 0:
		around.append(n - 1)
	if x < _POINTS - 1:
		around.append(n + 1)
	if n >= _POINTS:
		around.append(n - _POINTS)
	if n < _POINTS * (_POINTS - 1):
		around.append(n + _POINTS)
	return around
