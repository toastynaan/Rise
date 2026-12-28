extends RefCounted
## Shapes the ground of the forest: where the hills are and how steep. Used
## by tools/build_forest.gd.
##
## Every clearing is level, at the height of the hill it stands on. The land
## by the river is level too, at 0. Along the slide lines the ground follows
## the line. What lies between is smoothed, and never steeper than
## MOST_GRADE, so the swarm and the player can always walk it.
##
## All open land rolls in swells. A slide gains speed on more than about 9
## degrees and loses it on less, so land without swells is dead for a game
## about movement. Ramps stand on their slopes and point downhill: whoever
## slides over one takes off. See forest_ramps.gd.

const Layout: GDScript = preload("res://tools/forest_layout.gd")
const Lines: GDScript = preload("res://tools/forest_lines.gd")
const Ramps: GDScript = preload("res://tools/forest_ramps.gd")

## Meters up for each meter along. 0.6 is 31 degrees.
const MOST_GRADE: float = 0.6
const _POINTS: int = 161
const _CELL: float = 1.5
## The swells: how high from trough to crest, and how many meters from one
## crest to the next.
const _SWELL_HEIGHT: float = 8.0
const _SWELL_LENGTH: float = 52.0
## Higher makes the crests narrower and the slopes longer.
const _SWELL_EDGE: float = 1.25
## The swells fade out over this many meters around a place that needs its
## height, such as the rock tables.
const _CALM_FADE: float = 14.0
## Where hills overlap: 0 takes only the tallest, 1 piles them up.
const _HILLS_SHARE: float = 0.25
const _SMOOTH_PASSES: int = 14
const _LIMIT_PASSES: int = 40
## Around a place with a fixed height the land rises and falls like this at
## most. 0.5 is 27 degrees.
const _CONE_GRADE: float = 0.5
## Behind the lip of a ramp the ground may fall faster, in meters per cell. It
## stays below the step that the swarm can take, see build_forest.gd.
const _RAMP_STEP: float = 1.05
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
	# The high ground the player arrives on. From here one long hillside runs
	# down to the river.
	{"at": Vector2(0.0, 108.0), "stretch": Vector2(1.5, 1.0), "top": 18.0, "foot": 74.0, "height": 23.0},
	{"at": Vector2(73.0, 60.0), "stretch": Vector2(1.0, 1.0), "top": 11.0, "foot": 46.0, "height": 16.0},
	{"at": Vector2(-54.0, 40.0), "stretch": Vector2(1.0, 1.0), "top": 6.0, "foot": 36.0, "height": 13.0},
	{"at": Vector2(-96.0, 46.0), "stretch": Vector2(1.0, 1.0), "top": 11.0, "foot": 44.0, "height": 16.0},
	{"at": Vector2(96.0, 96.0), "stretch": Vector2(1.0, 1.0), "top": 11.0, "foot": 34.0, "height": 6.8},
	# The ridge between the river and the deep grove.
	{"at": Vector2(-10.0, -36.0), "stretch": Vector2(1.9, 1.0), "top": 4.0, "foot": 32.0, "height": 13.0},
	{"at": Vector2(45.0, -27.0), "stretch": Vector2(1.0, 1.0), "top": 10.0, "foot": 40.0, "height": 12.0},
	{"at": Vector2(66.0, -90.0), "stretch": Vector2(1.0, 1.0), "top": 5.0, "foot": 34.0, "height": 12.5},
	{"at": Vector2(-52.0, -100.0), "stretch": Vector2(1.0, 1.0), "top": 9.0, "foot": 46.0, "height": 17.0},
	{"at": Vector2(-104.0, -42.0), "stretch": Vector2(1.0, 1.3), "top": 5.0, "foot": 36.0, "height": 13.0},
	# The far corners, high enough to see the whole forest from.
	{"at": Vector2(100.0, -94.0), "stretch": Vector2(1.0, 1.0), "top": 11.0, "foot": 52.0, "height": 20.0},
	{"at": Vector2(106.0, -16.0), "stretch": Vector2(1.0, 1.0), "top": 5.0, "foot": 38.0, "height": 14.0},
	{"at": Vector2(-62.0, 78.0), "stretch": Vector2(1.0, 1.0), "top": 8.0, "foot": 38.0, "height": 15.0},
]


static func shape() -> GroundHeights:
	var ground: GroundHeights = GroundHeights.new()
	ground.cell = _CELL
	ground.points = _POINTS
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 4
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.frequency = 1.0 / _SWELL_LENGTH
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(_POINTS * _POINTS)
	for n in heights.size():
		heights[n] = _get_first_height(_get_place(n), noise)
	var is_fixed: PackedByteArray = PackedByteArray()
	is_fixed.resize(heights.size())
	_level_river(heights, is_fixed)
	for line: Dictionary in Lines.LINES:
		_lay_line(line, heights, is_fixed)
	_shape_grove(heights, is_fixed)
	ground.heights = heights
	_level_clearings(ground, heights, is_fixed)
	_stay_near_fixed(heights, is_fixed)
	for n in _SMOOTH_PASSES:
		_smooth(heights, is_fixed)
	for n in _LIMIT_PASSES:
		_limit(heights, is_fixed, MOST_GRADE * _CELL)
	ground.heights = heights
	Ramps.add(ground, heights, is_fixed)
	for n in _LIMIT_PASSES:
		_limit(heights, is_fixed, _RAMP_STEP)
	ground.heights = heights
	return ground


static func _get_place(n: int) -> Vector3:
	@warning_ignore("integer_division")
	return Vector3(n % _POINTS, 0.0, n / _POINTS) * _CELL - Vector3(1.0, 0.0, 1.0) * (_POINTS - 1) * _CELL * 0.5


static func _get_first_height(place: Vector3, noise: FastNoiseLite) -> float:
	# Where hills meet, the tallest counts in full and the rest a little.
	var tallest: float = 0.0
	var total: float = 0.0
	for hill in HILLS:
		var gap: Vector2 = (Vector2(place.x, place.z) - hill["at"]) / hill["stretch"]
		var rise: float = hill["height"] * (1.0 - smoothstep(hill["top"], hill["foot"], gap.length()))
		tallest = maxf(tallest, rise)
		total += rise
	var height: float = _get_swell(place, noise) + lerpf(tallest, total, _HILLS_SHARE)
	var from_water: float = RiverLine.get_gap(place) - RiverLine.HALF_WIDTH
	return height * smoothstep(4.0, 15.0, from_water)


## From 0 in a trough to _SWELL_HEIGHT on a crest.
static func _get_swell(place: Vector3, noise: FastNoiseLite) -> float:
	var share: float = clampf(noise.get_noise_2d(place.x, place.z) * 0.72 + 0.5, 0.0, 1.0)
	var height: float = pow(share, _SWELL_EDGE) * _SWELL_HEIGHT
	for calm: Vector4 in Layout.get_calm_places():
		height *= smoothstep(calm.w, calm.w + _CALM_FADE, Vector2(place.x - calm.x, place.z - calm.z).length())
	return height


## Both banks are level, at 0. `is_fixed` is 1 for each point that may not
## move any more.
static func _level_river(heights: PackedFloat32Array, is_fixed: PackedByteArray) -> void:
	for n in heights.size():
		if RiverLine.is_in(_get_place(n), 4.0):
			heights[n] = 0.0
			is_fixed[n] = 1


## Every clearing is level, at the height its middle has, or as close to it as
## the river, the lines and the clearings before it allow. So no two places
## stand side by side with a cliff between them.
static func _level_clearings(ground: GroundHeights, heights: PackedFloat32Array, is_fixed: PackedByteArray) -> void:
	var high: PackedFloat32Array = _spread(heights, is_fixed, 1.0)
	var low: PackedFloat32Array = _spread(heights, is_fixed, -1.0)
	var done: Array[Vector4] = []
	for clearing: Vector4 in Layout.get_clearings():
		var middle: Vector3 = Vector3(clearing.x, 0.0, clearing.z)
		var near: PackedInt32Array = _get_points_around(middle, clearing.w)
		var least: float = 0.0
		var most: float = 1000.0
		for n in near:
			if is_fixed[n] == 0:
				least = maxf(least, low[n])
				most = minf(most, high[n])
		for other in done:
			var gap: float = maxf(middle.distance_to(Vector3(other.x, 0.0, other.z)) - other.w - clearing.w, 0.0)
			least = maxf(least, other.y - gap * _CONE_GRADE)
			most = minf(most, other.y + gap * _CONE_GRADE)
		var level: float = (least + most) * 0.5
		if least <= most:
			level = clampf(ground.get_height(middle), least, most)
		elif least - most > 1.5:
			print("A step of %.1f m at the clearing at %.0v. Move it, or what is beside it." % [least - most, middle])
		done.append(Vector4(clearing.x, level, clearing.z, clearing.w))
		for n in near:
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


## Keeps the land inside a cone above and one below every fixed point, so it
## meets a level place in an even slope from all sides.
static func _stay_near_fixed(heights: PackedFloat32Array, is_fixed: PackedByteArray) -> void:
	var high: PackedFloat32Array = _spread(heights, is_fixed, 1.0)
	var low: PackedFloat32Array = _spread(heights, is_fixed, -1.0)
	for n in heights.size():
		if is_fixed[n] == 1:
			continue
		if low[n] > high[n]:
			heights[n] = (low[n] + high[n]) * 0.5
		else:
			heights[n] = clampf(heights[n], low[n], high[n])


## For every point, how high it may be with `side` 1, or how low with -1.
## Goes over the square from both ends, which carries each height as far as
## it reaches.
static func _spread(heights: PackedFloat32Array, is_fixed: PackedByteArray, side: float) -> PackedFloat32Array:
	var most: PackedFloat32Array = PackedFloat32Array()
	most.resize(heights.size())
	most.fill(1000.0)
	for n in heights.size():
		if is_fixed[n] == 1:
			most[n] = heights[n] * side
	var step: float = _CONE_GRADE * _CELL
	for turn in 4:
		for index in heights.size():
			var n: int = index
			var back: int = -1
			if turn % 2 == 1:
				n = heights.size() - 1 - index
				back = 1
			var x: int = n % _POINTS
			for way: Vector2i in [Vector2i(back, 0), Vector2i(0, back), Vector2i(back, back), Vector2i(-back, back)]:
				var other: int = n + way.x + way.y * _POINTS
				if x + way.x < 0 or x + way.x >= _POINTS or other < 0 or other >= heights.size():
					continue
				most[n] = minf(most[n], most[other] + step * Vector2(way).length())
	for n in most.size():
		most[n] *= side
	return most


## Takes the edge off whatever is still steeper than `most` meters per cell.
## It reads one copy and writes another, or it would leave streaks.
static func _limit(heights: PackedFloat32Array, is_fixed: PackedByteArray, most: float) -> void:
	var before: PackedFloat32Array = heights.duplicate()
	for z in range(1, _POINTS - 1):
		for n in range(z * _POINTS + 1, z * _POINTS + _POINTS - 1):
			if is_fixed[n] == 1:
				continue
			var low: float = maxf(maxf(before[n - 1], before[n + 1]), maxf(before[n - _POINTS], before[n + _POINTS])) - most
			var high: float = minf(minf(before[n - 1], before[n + 1]), minf(before[n - _POINTS], before[n + _POINTS])) + most
			if low > high:
				heights[n] = (low + high) * 0.5
			else:
				heights[n] = clampf(before[n], low, high)
