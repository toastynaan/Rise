extends RefCounted
## Decides where bushes and ferns grow. Used by tools/build_forest.gd.
##
## They hug the trees and the rocks, where nobody fights: in the open they
## would hide enemies. None grows on a path, a slide line or in a clearing.

## How many of the trees and rocks have something at their feet.
const _TREE_SHARE: float = 0.62
const _ROCK_SHARE: float = 0.75
## How far from the middle of a trunk or a rock.
const _FROM_TREE: Vector2 = Vector2(0.75, 1.7)
const _FROM_ROCK: Vector2 = Vector2(2.1, 2.9)
const _BLOOM_SHARE: float = 0.24
const _FERN_SHARE: float = 0.34

var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _is_open: Callable
var _places: PackedVector3Array = PackedVector3Array()
var _kinds: PackedInt32Array = PackedInt32Array()


## `is_open` tells whether a place has to stay free.
static func build(node: Node, ground: GroundHeights, trees: PackedVector3Array, rocks: PackedVector3Array, is_open: Callable) -> void:
	var builder: RefCounted = new()
	builder._dice.seed = 20261229
	builder._is_open = is_open
	for tree in trees:
		if builder._dice.randf() < _TREE_SHARE:
			for n in builder._dice.randi_range(1, 2):
				builder._grow(tree, _FROM_TREE)
	for rock in rocks:
		if builder._dice.randf() < _ROCK_SHARE:
			builder._grow(rock, _FROM_ROCK)
	node.set("places", builder._places)
	node.set("kinds", builder._kinds)
	node.set("ground", ground)
	print("Bushes: ", builder._places.size())


func _grow(beside: Vector3, gap: Vector2) -> void:
	var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, _dice.randf() * TAU) * _dice.randf_range(gap.x, gap.y)
	var place: Vector3 = Vector3(beside.x + out.x, _dice.randf_range(0.7, 1.25), beside.z + out.z)
	var luck: float = _dice.randf()
	if RiverLine.is_in(place, 1.2) or absf(place.x) > 117.0 or absf(place.z) > 117.0 or _is_open.call(place):
		return
	_places.append(place)
	if luck < _FERN_SHARE:
		_kinds.append(ForestBushes.Kind.FERN)
	elif luck < _FERN_SHARE + _BLOOM_SHARE:
		_kinds.append(ForestBushes.Kind.BLOOM)
	else:
		_kinds.append(ForestBushes.Kind.BUSH)
