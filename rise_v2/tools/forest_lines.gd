extends RefCounted
## The slide lines of the forest: runs of slopes, lips and landings made to
## be taken in one go. Used by tools/forest_hills.gd, which shapes the ground
## along them, and by tools/build_forest.gd, which keeps trees off them.
##
## A slide loses about 0.15 m of height for every meter it runs at 13 m/s. In
## the air it loses almost nothing. So every line is a steep drop, a lip that
## throws the player over a dip, and a landing that falls away again.
##
## tests/test_slide_lines.gd rides every line and checks that it never
## stops the player.

## How far the player jumps, in meters. THE ONE PLACE to change when movement
## changes: every dip and every pair of rock tables is as wide as these say.
## "run" is a jump at running speed, "slide" at a good slide (13 m/s), and
## "hill" at the end of a tall hill (18 m/s).
const GAPS: Dictionary = {"run": 5.0, "slide": 9.0, "hill": 12.0}

## The level middle of a line reaches this far to each side.
const HALF_WIDTH: float = 3.8
## Beyond that the line fades into the land over this many meters.
const FADE: float = 9.0
## No tree stands this close to a line's middle.
const FREE: float = 7.0
## Free ground past the end of a line, so that nobody crashes there.
const RUN_OUT: float = 16.0
const _STEP: float = 0.5
## Corners are rounded over this many meters. Lips stay sharp.
const _ROUND: float = 4.0

## Each point is a place on the map with its height as y. `lips` names the
## points that throw the player: with the width of the dip after it, or
## "river" for the river, or "drop" where the ground just falls away.
const LINES: Array[Dictionary] = [
	{"name": "First Run", "lips": {2: "slide", 4: "slide", 7: "river"}, "points": [
		Vector3(0, 23.0, 87), Vector3(-3.2, 14.4, 70), Vector3(-4.2, 15.2, 66.5), Vector3(-5, 12.8, 57),
		Vector3(-4, 8.8, 46), Vector3(-2, 6.6, 31), Vector3(0, 0.2, 14.8), Vector3(0.75, 1.4, 11.7),
		Vector3(1, 0.1, -3), Vector3(3, 0.4, -14)]},
	{"name": "West Road", "lips": {2: "slide", 4: "run"}, "points": [
		Vector3(-20, 18.9, 92), Vector3(-31, 11.1, 82), Vector3(-34, 11.1, 79.5), Vector3(-41, 7.6, 69),
		Vector3(-42.5, 7.0, 64), Vector3(-45, 6.4, 53)]},
	{"name": "West Leap", "lips": {2: "run", 5: "river"}, "points": [
		Vector3(-54, 12.4, 40.5), Vector3(-53, 8.1, 33), Vector3(-52.7, 8.4, 30.5), Vector3(-51.5, 6.6, 20),
		Vector3(-50, 0.1, 7), Vector3(-50, 0.8, 3.6), Vector3(-50, 0.1, -11), Vector3(-49, 0.4, -22)]},
	{"name": "East Run", "lips": {2: "hill", 4: "slide"}, "points": [
		Vector3(28, 18.6, 92), Vector3(39, 9.9, 80), Vector3(41.5, 10.6, 77.5), Vector3(50.5, 8.7, 65),
		Vector3(53, 5.7, 56), Vector3(57, 1.5, 43), Vector3(62, 0.4, 32)]},
	{"name": "Warden's Door", "lips": {2: "drop"}, "points": [
		Vector3(-9, 11.8, -38), Vector3(-6, 5.2, -50), Vector3(-5, 5.6, -53.5), Vector3(-2, 1.9, -61),
		Vector3(0, 1.4, -67), Vector3(0, 0.6, -73)]},
	{"name": "Broken Shoulder", "lips": {2: "slide", 4: "run"}, "points": [
		Vector3(63, 12.9, -89), Vector3(50, 5.1, -82.5), Vector3(46.5, 6.0, -81), Vector3(35, 3.6, -75),
		Vector3(31, 1.6, -72.5), Vector3(20, 0.4, -64)]},
	{"name": "Old Wood Run", "lips": {2: "run", 4: "slide"}, "points": [
		Vector3(-102, 12.6, -42), Vector3(-90, 6.4, -44), Vector3(-86.5, 6.8, -45), Vector3(-79, 5.6, -48),
		Vector3(-73, 3.6, -50), Vector3(-60, 0.4, -54), Vector3(-52, 0.3, -56)]},
	# One tall drop, straight at the river.
	{"name": "East Leap", "lips": {2: "river"}, "points": [
		Vector3(75, 11.0, 46), Vector3(74, 0.5, 21.5), Vector3(73.7, 1.4, 18.8), Vector3(73.3, 0.1, 3), Vector3(73, 0.4, -8)]},
	# Its end meets West Leap, so both can be taken in one go.
	{"name": "Red Bank", "lips": {2: "slide"}, "points": [
		Vector3(-82.5, 11.2, 37.5), Vector3(-73.5, 7.4, 32), Vector3(-71, 8.0, 30.5), Vector3(-61, 6.8, 25), Vector3(-56, 6.4, 22)]},
	{"name": "Hermit's Fall", "lips": {2: "slide"}, "points": [
		Vector3(-55.5, 10.0, -84), Vector3(-60, 6.0, -74.5), Vector3(-60.8, 6.6, -72), Vector3(-63, 2.8, -61), Vector3(-62.5, 1.0, -56)]},
	{"name": "Long Fall", "lips": {2: "slide", 4: "slide"}, "points": [
		Vector3(83.5, 15.4, -96.5), Vector3(73, 9.8, -100), Vector3(70, 10.5, -100.3), Vector3(57, 7.0, -101),
		Vector3(54, 7.4, -101), Vector3(41, 3.4, -100), Vector3(33, 1.8, -97)]},
	# Always the last one: the rock tables start at its lip.
	{"name": "Giant's Steps", "lips": {2: "drop"}, "points": [
		Vector3(38, 18.3, 97), Vector3(54, 9.8, 97), Vector3(57.5, 11.1, 97), Vector3(63, 9.0, 95.5),
		Vector3(70, 7.2, 91.5), Vector3(78, 5.8, 88)]},
]


## A line as places every half meter, with the height as y.
static func get_track(line: Dictionary) -> PackedVector3Array:
	var track: PackedVector3Array = PackedVector3Array()
	var stretch: PackedVector3Array = PackedVector3Array()
	var points: Array = line["points"]
	for n in points.size() - 1:
		var from: Vector3 = points[n]
		var to: Vector3 = points[n + 1]
		var lip: String = line["lips"].get(n, "")
		if lip != "":
			# What comes before a lip is rounded by itself, so it stays sharp.
			track.append_array(_round_off(stretch))
			stretch = PackedVector3Array()
			from = _add_dip(stretch, from, to, lip)
		_add_straight(stretch, from, to)
	stretch.append(points[-1])
	track.append_array(_round_off(stretch))
	return track


## Where the player should jump: the last place of ground at each lip.
static func get_lips(line: Dictionary) -> Array[Vector3]:
	var lips: Array[Vector3] = []
	for n: int in line["lips"]:
		lips.append(line["points"][n])
	return lips


## Which way a line runs at its end.
static func get_last_way(line: Dictionary) -> Vector3:
	var points: Array = line["points"]
	return (points[-1] - points[-2]).slide(Vector3.UP).normalized()


## The ground right after a lip. Returns where the line goes on from.
static func _add_dip(track: PackedVector3Array, lip: Vector3, to: Vector3, kind: String) -> Vector3:
	var way: Vector3 = (to - lip).slide(Vector3.UP).normalized()
	if kind == "river":
		_add_straight(track, lip, lip + way * 1.5)
		return Vector3(lip.x, to.y, lip.z) + way * (RiverLine.HALF_WIDTH * 2.0 + 0.5)
	if not GAPS.has(kind):
		return lip + way * 1.5 + Vector3.DOWN * 0.8
	# The dip is a step down with a small rise before the landing. Who flies
	# over it keeps the speed, and who rolls through it is not stopped.
	var gap: float = GAPS[kind]
	var share: float = gap / (to - lip).slide(Vector3.UP).length()
	var landing: Vector3 = lip + way * gap
	landing.y = minf(maxf(lerpf(lip.y, to.y, share), to.y), lip.y - 0.6)
	var low: Vector3 = Vector3(lip.x, landing.y - 0.45, lip.z)
	_add_straight(track, lip + way * 0.5, low + way * gap * 0.45)
	_add_straight(track, low + way * gap * 0.45, low + way * gap * 0.65)
	_add_straight(track, low + way * gap * 0.65, landing)
	return landing


static func _add_straight(track: PackedVector3Array, from: Vector3, to: Vector3) -> void:
	var count: int = maxi(ceili((to - from).slide(Vector3.UP).length() / _STEP), 1)
	for n in count:
		track.append(from.lerp(to, float(n) / count))


static func _round_off(stretch: PackedVector3Array) -> PackedVector3Array:
	var result: PackedVector3Array = stretch.duplicate()
	var reach: int = roundi(_ROUND * 0.5 / _STEP)
	for n in stretch.size():
		var near: int = mini(reach, mini(n, stretch.size() - 1 - n))
		var total: Vector3 = Vector3.ZERO
		for other in range(n - near, n + near + 1):
			total += stretch[other]
		result[n] = total / (near * 2 + 1)
	return result
