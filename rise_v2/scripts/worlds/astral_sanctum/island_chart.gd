class_name IslandChart
extends RefCounted
## The big shape of the Astral Sanctum: which islands hang where, how high,
## and what joins them. The plan (AstralSanctum) deals one out from the seed
## and asks it where land is. It knows nothing about what stands on it.
##
##   var chart: IslandChart = IslandChart.new(dice)
##   chart.shape_land(shape)
##
## From the arrival in the south the land goes down over a hub and a small
## island to the goal in the north. On one side a high flank carries the
## comet's slide, on the other a low one climbs. The seed says which side.

class Isle:
	var at: Vector2
	var radius: float
	var height: float
	var luck: Vector3
	## The directions in which ways leave it.
	var ways: Array[Vector2] = []

	func _init(place: Vector2, size: float, high: float, dice: RandomNumberGenerator) -> void:
		at = place
		radius = size
		height = high
		luck = Vector3(dice.randf(), dice.randf(), dice.randf()) * TAU

	## How far a place is inside the island. Below 0 it is outside.
	func get_depth(place: Vector2) -> float:
		var out: Vector2 = place - at
		var angle: float = out.angle()
		var wave: float = 0.09 * sin(angle * 2.0 + luck.x) + 0.065 * sin(angle * 3.0 + luck.y) + 0.04 * sin(angle * 5.0 + luck.z)
		return radius * (1.0 + wave) - out.length()

## GLASS is a sheet of dark glass with stars in it, STAIRS are slabs of marble
## with the sky between them.
enum Look { GLASS, STAIRS }

class Bridge:
	## x, height and z of every corner of the way.
	var points: Array[Vector3] = []
	var half_width: float = 4.0
	var look: Look = Look.GLASS
	## Holes to jump over: x, z and a radius.
	var gaps: Array[Vector3] = []

	func is_on(place: Vector2, extra: float = 0.0) -> bool:
		for n in points.size() - 1:
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(place, IslandChart.flat(points[n]), IslandChart.flat(points[n + 1]))
			if near.distance_to(place) < half_width + extra and not is_gap(near):
				return true
		return false

	## For a place on the middle line.
	func is_gap(place: Vector2) -> bool:
		for gap in gaps:
			if Vector2(gap.x, gap.y).distance_to(place) < gap.z:
				return true
		return false

	## A hole over the middle line of one part, `share` of its way along.
	func add_gap(part: int, share: float, length: float) -> void:
		var middle: Vector3 = points[part].lerp(points[part + 1], share)
		gaps.append(Vector3(middle.x, middle.z, length * 0.5))

## Name, x, z, radius and height. x is for a world whose high flank is west.
const _ISLES: Array[Array] = [
	[&"arrival", 0.0, 89.0, 19.0, 17.0], [&"hub", 0.0, 33.0, 25.0, 4.0], [&"middle", 0.0, -12.0, 15.0, 3.0], [&"goal", 0.0, -73.0, 36.0, 2.0],
	[&"high_near", -64.0, 58.0, 21.0, 15.0], [&"high_far", -76.0, -4.0, 22.0, 10.0], [&"high_end", -71.0, -73.0, 19.0, 6.0],
	[&"low_near", 62.0, 52.0, 21.0, 4.0], [&"low_far", 76.0, -10.0, 22.0, 8.0], [&"low_end", 71.0, -75.0, 19.0, 10.0],
	[&"prize", -35.0, -27.0, 9.5, 3.0]]
## From, to and half the width.
const _BRIDGES: Array[Array] = [
	[&"arrival", &"hub", 5.5], [&"hub", &"middle", 5.0], [&"middle", &"goal", 5.0],
	[&"arrival", &"high_near", 3.6], [&"arrival", &"low_near", 4.2], [&"hub", &"high_near", 3.6], [&"hub", &"low_near", 4.0],
	[&"high_near", &"high_far", 3.8], [&"high_far", &"high_end", 3.8], [&"high_end", &"goal", 4.2],
	[&"low_near", &"low_far", 3.8], [&"low_far", &"low_end", 3.8], [&"low_end", &"goal", 4.4],
	[&"high_far", &"prize", 3.0], [&"prize", &"middle", 3.0]]

var isles: Dictionary[StringName, Isle] = {}
var bridges: Array[Bridge] = []
## The narrow slide from the high flank to the prize, with two gaps.
var comet: Bridge = Bridge.new()
## 1 if the high flank is in the west, -1 if it is in the east.
var side: float = 1.0


func _init(dice: RandomNumberGenerator) -> void:
	if dice.randf() < 0.5:
		side = -1.0
	for row in _ISLES:
		var stray: Vector2 = Vector2(dice.randf_range(-3.0, 3.0), dice.randf_range(-3.0, 3.0))
		if row[1] == 0.0:
			stray = Vector2.ZERO
		isles[row[0]] = Isle.new(Vector2(row[1] * side, row[2]) + stray, row[3] * dice.randf_range(0.94, 1.06), row[4], dice)
	for row in _BRIDGES:
		_join(isles[row[0]], isles[row[1]], row[2], dice)
	# One more way across the sky, another one each run.
	var start: StringName = [&"hub", &"middle"][dice.randi_range(0, 1)]
	_join(isles[start], isles[&"low_far"], 3.4, dice)
	_add_comet()


static func flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


func is_isle(place: Vector2) -> bool:
	return get_depth(place) > 0.0


## How far inside the nearest island a place is.
func get_depth(place: Vector2) -> float:
	var best: float = -INF
	for isle: Isle in isles.values():
		if isle.at.distance_to(place) < isle.radius * 1.25:
			best = maxf(best, isle.get_depth(place))
	return best


func is_land(place: Vector2) -> bool:
	if is_isle(place):
		return true
	for bridge in bridges:
		if bridge.is_on(place):
			return true
	return false


func find_isle(place: Vector2) -> Isle:
	var best: Isle = null
	for isle: Isle in isles.values():
		if best == null or isle.at.distance_to(place) - isle.radius < best.at.distance_to(place) - best.radius:
			best = isle
	return best


## The heights of all land and of the ways between. The holes come later.
func shape_land(shape: WorldShape) -> void:
	shape.fill(_get_height)
	for bridge in bridges:
		for n in bridge.points.size() - 1:
			shape.ramp(bridge.points[n], bridge.points[n + 1], bridge.half_width + 0.5, 3.0)


## The heights of the islands, blended in the void between them. Without that
## limit_grade() would pull a high island down.
func _get_height(place: Vector2) -> float:
	var total: float = 0.0
	var sum: float = 0.0
	for isle: Isle in isles.values():
		var out: float = maxf(place.distance_to(isle.at) - isle.radius * 0.85, 0.6)
		var weight: float = 1.0 / (out * out)
		total += weight
		sum += weight * isle.height
	return sum / total


func _join(from: Isle, to: Isle, half_width: float, dice: RandomNumberGenerator) -> void:
	var way: Vector2 = (to.at - from.at).normalized()
	var a: Vector2 = from.at + way * from.radius * 0.5
	var b: Vector2 = to.at - way * to.radius * 0.5
	var bridge: Bridge = Bridge.new()
	bridge.points = [Vector3(a.x, from.height, a.y), Vector3(b.x, to.height, b.y)]
	bridge.half_width = half_width
	if dice.randf() < 0.4:
		bridge.look = Look.STAIRS
	bridges.append(bridge)
	from.ways.append(way)
	to.ways.append(-way)


func _add_comet() -> void:
	var start: Isle = isles[&"high_near"]
	var end: Isle = isles[&"prize"]
	comet.half_width = 3.2
	comet.points = [Vector3(start.at.x + 8.0 * side, start.height, start.at.y - 6.0), Vector3(-43.0 * side, 11.0, 33.0),
		Vector3(-37.5 * side, 6.5, 12.0), Vector3(-36.0 * side, 4.2, -8.0), Vector3(end.at.x, end.height, end.at.y)]
	comet.add_gap(1, 0.5, 6.0)
	comet.add_gap(3, 0.1, 9.0)
	bridges.append(comet)
	start.ways.append((flat(comet.points[1]) - start.at).normalized())
	end.ways.append((flat(comet.points[3]) - end.at).normalized())
