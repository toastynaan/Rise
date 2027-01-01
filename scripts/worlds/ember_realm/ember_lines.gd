class_name EmberLines
extends RefCounted
## The slide lines of the Ember Realm: steep drops, lips that throw the player
## over a dip or over lava, and landings that fall away again. EmberLand lays
## them into the ground. All places are given for one hand, see EmberLand.
##
## A slide loses about 0.15 m of height for each meter, and nothing in the air.
## A sharp corner at the foot of a slope costs half the speed, so corners are
## rounded. Only the lips stay sharp.

## `points` are places with their height as y. `lips` are the points that throw
## the player. The ground after a lip steps down.
const FIRST_RUN: Dictionary = {"lips": [2], "points": [
	Vector3(0, 15, 95), Vector3(0, 6.4, 73.5), Vector3(0, 7.1, 70), Vector3(0, 5.0, 61), Vector3(0, 2.2, 50), Vector3(0, 0.9, 42)]}
## Along the cliffs in the west and over the first river.
const CLIFF_RUN: Dictionary = {"lips": [2, 5, 9], "points": [
	Vector3(-26, 15, 94), Vector3(-42, 7.5, 86.5), Vector3(-45.4, 8.2, 85), Vector3(-55, 6.6, 80.5), Vector3(-62, 5.0, 77), Vector3(-65, 5.5, 75.2),
	Vector3(-73, 4.3, 69), Vector3(-81, 3.1, 61.5), Vector3(-86.5, 2.5, 54), Vector3(-88.5, 3.2, 50.5), Vector3(-92, 1.7, 41), Vector3(-93, 0.9, 28), Vector3(-92, 0.6, 14)]}
## From the hill over the second river to the gateway.
const STAR_RUN: Dictionary = {"lips": [2], "points": [
	Vector3(78, 15.6, -14), Vector3(67.2, 7.8, -31.5), Vector3(63.0, 8.8, -39.8), Vector3(56.5, 6.0, -53), Vector3(51.5, 4.4, -62), Vector3(41, 2.6, -69), Vector3(27, 1.6, -74)]}
## The hardest one: two leaps over the lava sea, to the great chest.
const SEA_LEAP: Dictionary = {"lips": [2, 5], "points": [
	Vector3(86, 16, 0), Vector3(95.5, 8.5, 18), Vector3(98, 9.3, 24.5), Vector3(101.5, 6.2, 35), Vector3(103.2, 4.0, 45), Vector3(103.4, 4.6, 50.5)]}
const ALL: Array[Dictionary] = [FIRST_RUN, CLIFF_RUN, STAR_RUN, SEA_LEAP]

## The level middle of a line reaches this far to each side, and fades into
## the land over this many meters more.
const HALF: float = 3.7
const _FADE: float = 6.0
const _ROUND: float = 4.0
## The step after a lip: how far, and how deep.
const _STEP: Vector2 = Vector2(1.5, 0.8)


## The middle of a line. `side` mirrors it.
static func get_track(line: Dictionary, side: float) -> PackedVector3Array:
	var points: Array = line["points"]
	var track: PackedVector3Array = PackedVector3Array()
	for n in points.size():
		var here: Vector3 = points[n]
		if n == 0 or n == points.size() - 1:
			track.append(here)
		elif n in line["lips"]:
			track.append(here)
			track.append(here + (points[n + 1] - here).slide(Vector3.UP).normalized() * _STEP.x + Vector3.DOWN * _STEP.y)
		else:
			_round_corner(track, points[n - 1], here, points[n + 1])
	for n in track.size():
		track[n].x *= side
	return track


## Lays a line into the land and marks in `kept` where it lies.
static func lay(shape: WorldShape, line: Dictionary, side: float, kept: PackedByteArray) -> void:
	var track: PackedVector3Array = get_track(line, side)
	var gaps: Dictionary = {}
	var heights: Dictionary = {}
	for part in track.size() - 1:
		_measure(track[part], track[part + 1], gaps, heights)
	for n: int in gaps:
		var share: float = smoothstep(HALF, HALF + _FADE, gaps[n])
		shape.heights[n] = lerpf(heights[n], shape.heights[n], share)
		if gaps[n] < HALF + 1.6:
			kept[n] = 1


## For every point of the grid near a part of the track: how far it is, and
## how high the track is there. The nearest part counts.
static func _measure(from: Vector3, to: Vector3, gaps: Dictionary, heights: Dictionary) -> void:
	var a: Vector2 = Vector2(from.x, from.z)
	var b: Vector2 = Vector2(to.x, to.z)
	var reach: Vector2 = Vector2.ONE * (HALF + _FADE)
	var low: Vector2i = Vector2i(((a.min(b) - reach) / WorldShape.CELL).ceil()) + Vector2i.ONE * ((WorldShape.POINTS - 1) / 2)
	var high: Vector2i = Vector2i(((a.max(b) + reach) / WorldShape.CELL).floor()) + Vector2i.ONE * ((WorldShape.POINTS - 1) / 2)
	for z in range(maxi(low.y, 0), mini(high.y, WorldShape.POINTS - 1) + 1):
		for x in range(maxi(low.x, 0), mini(high.x, WorldShape.POINTS - 1) + 1):
			var place: Vector2 = Vector2(x, z) * WorldShape.CELL - Vector2.ONE * WorldShape.HALF
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(place, a, b)
			var gap: float = place.distance_to(near)
			var n: int = z * WorldShape.POINTS + x
			if gap < reach.x and gap < float(gaps.get(n, INF)):
				gaps[n] = gap
				heights[n] = lerpf(from.y, to.y, a.distance_to(near) / maxf(a.distance_to(b), 0.01))


static func _round_corner(track: PackedVector3Array, before: Vector3, corner: Vector3, after: Vector3) -> void:
	var start: Vector3 = corner.move_toward(before, minf(_ROUND, corner.distance_to(before) * 0.45))
	var end: Vector3 = corner.move_toward(after, minf(_ROUND, corner.distance_to(after) * 0.45))
	for n in 5:
		var share: float = n / 4.0
		track.append(start.lerp(corner, share).lerp(corner.lerp(end, share), share))
