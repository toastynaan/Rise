extends RefCounted
## Makes sure that the landmark is seen from the paths. Used by
## tools/build_forest.gd.
##
## It looks from every few meters of every path at the landmark. Where the
## landmark is hidden, it takes away just the trees that stand in between.

const Layout: GDScript = preload("res://tools/forest_layout.gd")

const _STEP: float = 5.0
## The camera is this high above the ground.
const _EYE: float = 3.0
const _MIDDLE: float = 23.0
const _RADIUS: float = 21.0
## So many of its points have to be seen.
const _ENOUGH: int = 3
## Closer than this the landmark is right in front of the player.
const _NEAR: float = -75.0
## The outline of a tree of size 1: where the crown starts and how wide it is.
const _CROWN_FROM: float = 0.38
const _CROWN_WIDTH: float = 2.4
const _TRUNK_WIDTH: float = 0.4

var _ground: GroundHeights
var _trees: PackedVector3Array


## Returns the trees that may stay.
static func open(trees: PackedVector3Array, ground: GroundHeights) -> PackedVector3Array:
	var views: RefCounted = new()
	views._ground = ground
	views._trees = trees
	var eyes: Array[Vector3] = views._get_eyes()
	var before: int = eyes.filter(views._is_seen).size()
	for eye in eyes:
		if not views._is_seen(eye):
			views._open_from(eye)
	var after: int = eyes.filter(views._is_seen).size()
	print("The landmark is seen from %d%% of the paths (%d%% before %d trees went)" % [
		100 * after / eyes.size(), 100 * before / eyes.size(), trees.size() - views._trees.size()])
	return views._trees


func _get_eyes() -> Array[Vector3]:
	var eyes: Array[Vector3] = []
	for path: Array in Layout.PATHS:
		for n in path.size() - 1:
			var steps: int = maxi(int(path[n].distance_to(path[n + 1]) / _STEP), 1)
			for step in steps:
				var place: Vector3 = path[n].lerp(path[n + 1], float(step) / steps)
				if place.z > _NEAR:
					eyes.append(_ground.put(place) + Vector3.UP * _EYE)
	return eyes


## The seal in the middle first, then the stones of the ring above the trees.
func _get_targets() -> Array[Vector3]:
	var middle: Vector3 = Layout.LANDMARK + Vector3.UP * _MIDDLE
	var targets: Array[Vector3] = [middle]
	for n in 5:
		var angle: float = PI * n / 4.0
		targets.append(middle + Vector3(cos(angle), sin(angle), 0.0) * _RADIUS)
	return targets


func _is_seen(eye: Vector3) -> bool:
	var count: int = 0
	for target in _get_targets():
		if _is_over_hills(eye, target) and _find_between(eye, target).is_empty():
			count += 1
	return count >= _ENOUGH


## Frees the points that take the fewest trees.
func _open_from(eye: Vector3) -> void:
	var ways: Array[PackedInt32Array] = []
	for target in _get_targets():
		if _is_over_hills(eye, target):
			ways.append(_find_between(eye, target))
	ways.sort_custom(func(a: PackedInt32Array, b: PackedInt32Array) -> bool: return a.size() < b.size())
	var gone: Dictionary = {}
	for way in ways.slice(0, _ENOUGH):
		for index in way:
			gone[index] = true
	var kept: PackedVector3Array = PackedVector3Array()
	for n in _trees.size():
		if not gone.has(n):
			kept.append(_trees[n])
	_trees = kept


func _is_over_hills(eye: Vector3, target: Vector3) -> bool:
	var steps: int = int(eye.distance_to(target) / 3.0)
	for n in range(1, steps):
		var place: Vector3 = eye.lerp(target, float(n) / steps)
		if _ground.get_height(place) > place.y:
			return false
	return true


## The trees that hide `target`.
func _find_between(eye: Vector3, target: Vector3) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	var way: Vector2 = Vector2(target.x - eye.x, target.z - eye.z)
	var length: float = way.length()
	way /= length
	for n in _trees.size():
		var tree: Vector3 = _trees[n]
		var gap: Vector2 = Vector2(tree.x - eye.x, tree.z - eye.z)
		var along: float = gap.dot(way)
		var aside: float = absf(gap.cross(way))
		if along < 1.0 or along > length or aside > 3.0:
			continue
		var height: float = lerpf(eye.y, target.y, along / length) - _ground.get_height(tree)
		var share: float = height / (TreeShapes.HEIGHT * tree.y)
		var width: float = _TRUNK_WIDTH * tree.y
		if share > _CROWN_FROM:
			width = _CROWN_WIDTH * tree.y * (1.0 - share) / (1.0 - _CROWN_FROM)
		if share > 0.0 and share < 1.0 and aside < width:
			found.append(n)
	return found
