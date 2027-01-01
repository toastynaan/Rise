class_name ForestBushes
extends Node3D
## Bushes and ferns at the feet of the trees and along the rocks. Nobody
## bumps into them. They give way to the player, and a blast or a cut tears
## them to leaves.
##
## `places` has one entry per bush: x and z are where it stands and y is its
## size. `kinds` says what it is. Both are filled by tools/build_forest.gd,
## which keeps them out of the open, where they would hide enemies.

enum Kind {
	BUSH,
	## A bush with flowers in one colour.
	BLOOM,
	FERN,
}

const _PATCH: float = 40.0
const _SEEN_FROM: float = 95.0
const _LOOKUP: float = 6.0
const _BLAST_FORCE: float = 3.0
## A blade cuts what is this close to the player and to the line of the cut.
const _CUT_REACH: float = 3.4
const _CUT_WIDTH: float = 1.4
## Past this many in one blow, they vanish without a burst of leaves.
const _MOST_BURSTS: int = 3
const _GONE: Transform3D = Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0.0, -50.0, 0.0))

@export var places: PackedVector3Array = PackedVector3Array()
@export var kinds: PackedInt32Array = PackedInt32Array()
@export var ground: GroundHeights
## Nothing grows here in this run, as x, y, z and width. Set by ForestDeal.
@export var open_spots: Array[Vector4] = []

var torn_count: int = 0

## Square to the bushes in it.
var _lookup: Dictionary = {}
## For each bush, its batch and its place in it. Null once it is gone.
var _batch_of: Array[MultiMesh] = []
var _slot_of: PackedInt32Array = PackedInt32Array()
var _player: PlayerController


func _ready() -> void:
	add_to_group(BreakableWall.WALL_GROUP)
	_batch_of.resize(places.size())
	_slot_of.resize(places.size())
	var members: Dictionary = {}
	for index in places.size():
		if _is_open(places[index]):
			continue
		var key: Vector3i = Vector3i(floori(places[index].x / _PATCH), kinds[index], floori(places[index].z / _PATCH))
		members.get_or_add(key, PackedInt32Array())
		members[key].append(index)
		var square: Vector2i = _get_square(places[index])
		_lookup.get_or_add(square, PackedInt32Array())
		_lookup[square].append(index)
	for key: Vector3i in members:
		_add_batch(key, members[key])
	_connect.call_deferred()


## Called by Destruction.blast(). Never counts as a hit on something solid.
func try_break(origin: Vector3, radius: float, force: float) -> bool:
	if force >= _BLAST_FORCE:
		var bursts: int = 0
		for index in _get_near(origin, radius + 0.6):
			_tear(index, bursts < _MOST_BURSTS)
			bursts += 1
	return false


func _connect() -> void:
	_player = PlayerController.find(self)
	if _player != null:
		_player.offense.blade_cut.connect(_on_blade_cut)


func _on_blade_cut(direction: Vector3) -> void:
	var from: Vector3 = _player.global_position
	var way: Vector3 = direction.slide(Vector3.UP).normalized()
	var bursts: int = 0
	for index in _get_near(from, _CUT_REACH):
		var gap: Vector3 = Vector3(places[index].x - from.x, 0.0, places[index].z - from.z)
		if gap.dot(way) > -0.5 and (gap - way * gap.dot(way)).length() < _CUT_WIDTH:
			_tear(index, bursts < _MOST_BURSTS)
			bursts += 1


func _tear(index: int, has_burst: bool) -> void:
	_batch_of[index].set_instance_transform(_slot_of[index], _GONE)
	_batch_of[index] = null
	torn_count += 1
	if has_burst:
		LeafPuff.burst(self, ground.put(places[index]) + Vector3.UP * 0.6, 1.0)


## The bushes that still stand within `reach` of a place, flat on the ground.
func _get_near(place: Vector3, reach: float) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	var low: Vector2i = _get_square(place - Vector3(reach, 0.0, reach))
	var high: Vector2i = _get_square(place + Vector3(reach, 0.0, reach))
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			for index: int in _lookup.get(Vector2i(x, z), PackedInt32Array()):
				if _batch_of[index] != null and Vector2(places[index].x - place.x, places[index].z - place.z).length() < reach:
					found.append(index)
	return found


func _is_open(place: Vector3) -> bool:
	return open_spots.any(func(spot: Vector4) -> bool: return Vector2(place.x - spot.x, place.z - spot.z).length() < spot.w)


func _get_square(place: Vector3) -> Vector2i:
	return Vector2i(floori(place.x / _LOOKUP), floori(place.z / _LOOKUP))


func _add_batch(key: Vector3i, indices: PackedInt32Array) -> void:
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = BushShapes.make(key.y as Kind)
	batch.instance_count = indices.size()
	for slot in indices.size():
		var index: int = indices[slot]
		_batch_of[index] = batch
		_slot_of[index] = slot
		var size: Vector3 = Vector3.ONE * places[index].y
		batch.set_instance_transform(slot, Transform3D(Basis(Vector3.UP, index * 2.4).scaled(size), ground.put(places[index])))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = ForestLook.get_leaves(true)
	var middle: Vector3 = Vector3((key.x + 0.5) * _PATCH, 0.0, (key.z + 0.5) * _PATCH)
	node.custom_aabb = AABB(middle - Vector3(_PATCH * 0.55, 1.0, _PATCH * 0.55), Vector3(_PATCH * 1.1, 24.0, _PATCH * 1.1))
	node.visibility_range_end = _SEEN_FROM
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
