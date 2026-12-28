class_name WorldShape
extends RefCounted
## Shapes the ground of a world while it is being planned: hills, terraces,
## ramps, pits, and the map of its paths. WorldFloor makes one, a world's
## _plan() works on it, and WorldGround draws the result.
##
##   shape.raise(Vector2(0, 90), 14.0, 46.0, 12.0)      a hill
##   shape.level(Vector2(40, 10), 9.0, 5.0)             a flat place on it
##   shape.ramp(Vector3(0, 0, 60), Vector3(0, 8, 30), 5.0)
##   shape.smooth(8)
##   shape.limit_grade(0.55)                            everyone can walk it
##   shape.dig_line([a, b, c], 5.0)                     water, lava or a chasm
##   shape.paint_line(WorldShape.PATH, a, b, 0.8, 3.2)
##
## Heights are in meters and must not be below 0. A ground that rises more
## than 0.55 m for each meter is a cliff: the player slides off it, and
## enemies climb it only up to 2.5 m. That is allowed where you want a cliff.
## Do the cliffs after limit_grade().
##
## Pits go down to BOTTOM, whatever the height around them is. NavGrid takes
## everything below -1 as deep water, so no enemy walks in.

const SIZE: float = 240.0
const HALF: float = 120.0
const CELL: float = 1.5
const POINTS: int = 161
## Where the ground of a pit is.
const BOTTOM: float = -4.5
## The three colours of the map.
const PATH: int = 0
const WORN: int = 1
const VEIN: int = 2
const _PIXELS: int = 480

var heights: PackedFloat32Array = PackedFloat32Array()
## 1 where a pit is.
var pits: PackedByteArray = PackedByteArray()

var _pixels: PackedByteArray = PackedByteArray()


func _init() -> void:
	heights.resize(POINTS * POINTS)
	pits.resize(POINTS * POINTS)
	_pixels.resize(_PIXELS * _PIXELS * 3)


## Sets every height. `height_of` gets a Vector2 of x and z.
func fill(height_of: Callable) -> void:
	for n in heights.size():
		heights[n] = height_of.call(get_place(n))


## Adds to every height.
func add(height_of: Callable) -> void:
	for n in heights.size():
		heights[n] += height_of.call(get_place(n))


## Low waves over all the land.
func roll(height: float, width: float, luck: int) -> void:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = luck
	noise.frequency = 1.0 / width
	noise.fractal_octaves = 2
	add(func(at: Vector2) -> float: return height * (0.5 + 0.5 * noise.get_noise_2d(at.x, at.y)))


## A round hill. Up to `top` from its middle it is level, at `foot` it ends.
func raise(at: Vector2, top: float, foot: float, height: float, stretch: Vector2 = Vector2.ONE) -> void:
	_change(at, foot * maxf(stretch.x, stretch.y), func(n: int, place: Vector2) -> void:
		var share: float = 1.0 - smoothstep(top, foot, ((place - at) / stretch).length())
		heights[n] = maxf(heights[n], height * share))


## Makes a round place level. Without `height` it takes the one it has.
func level(at: Vector2, radius: float, edge: float, height: float = NAN) -> void:
	if is_nan(height):
		height = get_height(at)
	_change(at, radius + edge, func(n: int, place: Vector2) -> void:
		heights[n] = lerpf(height, heights[n], smoothstep(radius, radius + edge, place.distance_to(at))))


## The same for a rectangle. `turn` is in radians.
func level_box(at: Vector2, size: Vector2, edge: float, height: float = NAN, turn: float = 0.0) -> void:
	if is_nan(height):
		height = get_height(at)
	_change(at, size.length() * 0.5 + edge, func(n: int, place: Vector2) -> void:
		var out: Vector2 = ((place - at).rotated(-turn).abs() - size * 0.5).max(Vector2.ZERO)
		heights[n] = lerpf(height, heights[n], smoothstep(0.0, maxf(edge, 0.01), out.length())))


## A straight way from one height to another. The y of both ends counts.
func ramp(from: Vector3, to: Vector3, half_width: float, edge: float = 2.0) -> void:
	var a: Vector2 = Vector2(from.x, from.z)
	var b: Vector2 = Vector2(to.x, to.z)
	_change((a + b) * 0.5, a.distance_to(b) * 0.5 + half_width + edge, func(n: int, place: Vector2) -> void:
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(place, a, b)
		var height: float = lerpf(from.y, to.y, a.distance_to(near) / maxf(a.distance_to(b), 0.01))
		heights[n] = lerpf(height, heights[n], smoothstep(half_width, half_width + maxf(edge, 0.01), place.distance_to(near))))


func smooth(passes: int) -> void:
	for count in passes:
		var old: PackedFloat32Array = heights.duplicate()
		for z in range(1, POINTS - 1):
			for x in range(1, POINTS - 1):
				var n: int = z * POINTS + x
				heights[n] = old[n] * 0.5 + (old[n - 1] + old[n + 1] + old[n - POINTS] + old[n + POINTS]) * 0.125


## Lowers what is too steep until everyone can walk it.
func limit_grade(most: float = 0.55) -> void:
	var step: float = most * CELL
	for count in 4:
		for z in POINTS:
			for x in POINTS:
				var n: int = z * POINTS + x
				if x > 0:
					heights[n] = minf(heights[n], heights[n - 1] + step)
				if z > 0:
					heights[n] = minf(heights[n], heights[n - POINTS] + step)
		for z in range(POINTS - 1, -1, -1):
			for x in range(POINTS - 1, -1, -1):
				var n: int = z * POINTS + x
				if x < POINTS - 1:
					heights[n] = minf(heights[n], heights[n + 1] + step)
				if z < POINTS - 1:
					heights[n] = minf(heights[n], heights[n + POINTS] + step)


## Digs wherever `is_deep` says so. It gets a Vector2 of x and z.
func dig(is_deep: Callable) -> void:
	for n in pits.size():
		if is_deep.call(get_place(n)):
			pits[n] = 1


func dig_disc(at: Vector2, radius: float) -> void:
	_change(at, radius, func(n: int, place: Vector2) -> void:
		if place.distance_to(at) < radius:
			pits[n] = 1)


func dig_line(points: PackedVector2Array, half_width: float) -> void:
	for part in points.size() - 1:
		var a: Vector2 = points[part]
		var b: Vector2 = points[part + 1]
		_change((a + b) * 0.5, a.distance_to(b) * 0.5 + half_width, func(n: int, place: Vector2) -> void:
			if place.distance_to(Geometry2D.get_closest_point_to_segment(place, a, b)) < half_width:
				pits[n] = 1)


## Fills a pit again, for a bridge of rock or an island.
func fill_disc(at: Vector2, radius: float) -> void:
	_change(at, radius, func(n: int, place: Vector2) -> void:
		if place.distance_to(at) < radius:
			pits[n] = 0)


func fill_line(from: Vector2, to: Vector2, half_width: float) -> void:
	_change((from + to) * 0.5, from.distance_to(to) * 0.5 + half_width, func(n: int, place: Vector2) -> void:
		if place.distance_to(Geometry2D.get_closest_point_to_segment(place, from, to)) < half_width:
			pits[n] = 0)


## True if a pit is within `margin` meters.
func is_pit(at: Vector2, margin: float = 0.0) -> bool:
	var reach: int = ceili(margin / CELL)
	var middle: Vector2i = _to_point(at)
	for z in range(maxi(middle.y - reach, 0), mini(middle.y + reach, POINTS - 1) + 1):
		for x in range(maxi(middle.x - reach, 0), mini(middle.x + reach, POINTS - 1) + 1):
			if pits[z * POINTS + x] == 1 and get_place(z * POINTS + x).distance_to(at) <= margin + CELL * 0.71:
				return true
	return false


## The height of the land, as if there were no pits.
func get_height(at: Vector2) -> float:
	var x: float = clampf(at.x / CELL + (POINTS - 1) * 0.5, 0.0, POINTS - 1.0)
	var z: float = clampf(at.y / CELL + (POINTS - 1) * 0.5, 0.0, POINTS - 1.0)
	var left: int = mini(int(x), POINTS - 2)
	var near: int = mini(int(z), POINTS - 2)
	var row: int = near * POINTS + left
	return lerpf(lerpf(heights[row], heights[row + 1], x - left), lerpf(heights[row + POINTS], heights[row + POINTS + 1], x - left), z - near)


## How much the land rises for each meter at a place.
func get_grade(at: Vector2) -> float:
	var x: float = get_height(at + Vector2(CELL, 0.0)) - get_height(at - Vector2(CELL, 0.0))
	var z: float = get_height(at + Vector2(0.0, CELL)) - get_height(at - Vector2(0.0, CELL))
	return Vector2(x, z).length() / (CELL * 2.0)


## Draws into one colour of the map, PATH, WORN or VEIN. It is full up to
## `inner` meters from the line and gone at `outer`.
func paint_line(channel: int, from: Vector2, to: Vector2, inner: float, outer: float) -> void:
	var scale: float = _PIXELS / SIZE
	var low: Vector2 = (from.min(to) + Vector2.ONE * (HALF - outer)) * scale
	var high: Vector2 = (from.max(to) + Vector2.ONE * (HALF + outer)) * scale
	for y in range(maxi(int(low.y), 0), mini(int(high.y), _PIXELS - 1) + 1):
		for x in range(maxi(int(low.x), 0), mini(int(high.x), _PIXELS - 1) + 1):
			var place: Vector2 = Vector2(x + 0.5, y + 0.5) / scale - Vector2.ONE * HALF
			var gap: float = place.distance_to(Geometry2D.get_closest_point_to_segment(place, from, to))
			var at: int = (y * _PIXELS + x) * 3 + channel
			_pixels[at] = maxi(_pixels[at], roundi(255.0 * (1.0 - smoothstep(inner, outer, gap))))


func paint_disc(channel: int, at: Vector2, inner: float, outer: float) -> void:
	paint_line(channel, at, at, inner, outer)


func make_ground() -> GroundHeights:
	var ground: GroundHeights = GroundHeights.new()
	ground.cell = CELL
	ground.points = POINTS
	ground.heights = heights
	return ground


func make_map() -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(_PIXELS, _PIXELS, false, Image.FORMAT_RGB8, _pixels))


## Where a point of the grid is.
func get_place(n: int) -> Vector2:
	@warning_ignore("integer_division")
	return Vector2(n % POINTS, n / POINTS) * CELL - Vector2.ONE * HALF


func _to_point(at: Vector2) -> Vector2i:
	return Vector2i(((at + Vector2.ONE * HALF) / CELL).round())


## Calls `change` with the number and the place of every point within `reach`.
func _change(at: Vector2, reach: float, change: Callable) -> void:
	var low: Vector2i = (_to_point(at - Vector2.ONE * reach) - Vector2i.ONE).max(Vector2i.ZERO)
	var high: Vector2i = (_to_point(at + Vector2.ONE * reach) + Vector2i.ONE).min(Vector2i.ONE * (POINTS - 1))
	for z in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var n: int = z * POINTS + x
			change.call(n, get_place(n))
