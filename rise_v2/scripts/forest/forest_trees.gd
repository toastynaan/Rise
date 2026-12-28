class_name ForestTrees
extends Node3D
## Every standing tree of the forest: draws them, makes them solid, and
## fells them.
##
##   ForestTrees.find(self).blast(place, radius, force)
##
## A tree falls when a blast of BREAK_FORCE or more reaches its trunk, or
## when the player's blades cut next to it. Destruction.blast() passes every
## blast on, so attacks do not need to know about trees.
##
## `places` has one entry per tree: x and z are where it stands and y is its
## size. It is filled by tools/build_forest.gd. TreeShapes says which kind of
## tree grows where. The trees are drawn in square patches, so that what is
## behind the camera costs nothing, and far patches have fewer leaves. What
## happens to a tree that falls is in FallingTree.

## A tree has come loose. `foot` is where it stood.
signal felled(foot: Vector3)

const GROUP: String = "forest_trees"
## The physics layer of the trunks. The camera does not collide with it.
const LAYER: int = 32
const BREAK_FORCE: float = 9.0
## The most trees falling or lying at once. Past it a tree just bursts.
const MOST_FALLING: int = 14
const _GLADE_SHARE: int = 6
const _PATCH: float = 40.0
const _SEEN_FROM: float = 190.0
## Patches further away than this have fewer leaves, in meters.
const _NEAR_UNTIL: float = 56.0
const _TRUNK_RADIUS: float = 0.55
## A blade fells trees this close to the player and this far to the side of
## the cut.
const _CUT_REACH: float = 4.2
const _CUT_WIDTH: float = 1.9
## The size of the squares used to look trees up by place.
const _LOOKUP: float = 8.0
const _GONE: Transform3D = Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0.0, -50.0, 0.0))

@export var places: PackedVector3Array = PackedVector3Array()
@export var ground: GroundHeights
## No tree stands here in this run, as x, y, z and width. Set by ForestDeal.
@export var open_spots: Array[Vector4] = []
## Only one tree in _GLADE_SHARE stands here.
@export var glades: Array[Vector4] = []

var falling: int = 0
var fallen: int = 0

var _bodies: Array[StaticBody3D] = []
## Square to the trees in it.
var _lookup: Dictionary = {}
## A group is all trees of one kind in one patch. For each tree, its group and
## its place in it.
var _group_of: PackedInt32Array = PackedInt32Array()
var _slot_of: PackedInt32Array = PackedInt32Array()
## For each group, its trees as they look from near and from far, and its
## stumps.
var _near: Array[MultiMesh] = []
var _far: Array[MultiMesh] = []
var _stumps: Array[MultiMesh] = []
var _shape: CylinderShape3D = CylinderShape3D.new()
var _player: PlayerController


static func find(node: Node) -> ForestTrees:
	return node.get_tree().get_first_node_in_group(GROUP) as ForestTrees


func _ready() -> void:
	add_to_group(GROUP)
	_clear_spots()
	_shape.radius = _TRUNK_RADIUS
	_shape.height = TreeShapes.HEIGHT
	_bodies.resize(places.size())
	_draw_patches()
	for index in places.size():
		_add_body(index)
		_note_place(index)
	_connect.call_deferred()


func is_standing(index: int) -> bool:
	return _bodies[index] != null


## Fells every tree a blast reaches. Returns how many fell.
func blast(origin: Vector3, radius: float, force: float) -> int:
	if force < BREAK_FORCE:
		return 0
	var hit: PackedInt32Array = get_near(origin, radius + _TRUNK_RADIUS)
	for index in hit:
		fell(index, (get_foot(index) - origin).slide(Vector3.UP))
	return hit.size()


## The standing trees within `reach` of a place, flat on the ground.
func get_near(place: Vector3, reach: float) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	var low: Vector2i = _get_square(place - Vector3(reach, 0.0, reach))
	var high: Vector2i = _get_square(place + Vector3(reach, 0.0, reach))
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			for index: int in _lookup.get(Vector2i(x, z), PackedInt32Array()):
				if _bodies[index] == null:
					continue
				var gap: Vector2 = Vector2(places[index].x - place.x, places[index].z - place.z)
				if gap.length_squared() <= reach * reach:
					found.append(index)
	return found


## Fells one tree toward `way`. `row` counts the trees that pushed each other
## over before it, this one included.
func fell(index: int, way: Vector3, row: int = 1) -> void:
	if _bodies[index] == null:
		return
	_bodies[index].queue_free()
	_bodies[index] = null
	fallen += 1
	felled.emit(get_foot(index))
	var place: Transform3D = _get_transform(index)
	var group: int = _group_of[index]
	_near[group].set_instance_transform(_slot_of[index], _GONE)
	_far[group].set_instance_transform(_slot_of[index], _GONE)
	_stumps[group].set_instance_transform(_slot_of[index], place)
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.nav.queue_resample(AABB(place.origin - Vector3(0.7, 0.0, 0.7), Vector3(1.4, 1.0, 1.4)))
	LeafPuff.burst(self, place * Vector3(0.0, TreeShapes.HEIGHT * 0.65, 0.0), 2.4)
	if falling >= MOST_FALLING:
		return
	falling += 1
	FallingTree.start(self, place, way, TreeShapes.kind_at(places[index]), row).finished.connect(func() -> void: falling -= 1)


func get_foot(index: int) -> Vector3:
	return ground.put(places[index])


func _clear_spots() -> void:
	var kept: PackedVector3Array = PackedVector3Array()
	for n in places.size():
		var is_open: bool = _is_in(places[n], open_spots)
		if n % _GLADE_SHARE != 0:
			is_open = is_open or _is_in(places[n], glades)
		if not is_open:
			kept.append(places[n])
	places = kept


func _is_in(place: Vector3, spots: Array[Vector4]) -> bool:
	for spot in spots:
		if Vector2(place.x - spot.x, place.z - spot.z).length() < spot.w:
			return true
	return false


func _connect() -> void:
	_player = PlayerController.find(self)
	if _player != null:
		_player.offense.blade_cut.connect(_on_blade_cut)


func _on_blade_cut(direction: Vector3) -> void:
	var from: Vector3 = _player.global_position
	var way: Vector3 = direction.slide(Vector3.UP).normalized()
	for index in get_near(from, _CUT_REACH + _CUT_WIDTH):
		var gap: Vector3 = get_foot(index) - from
		gap.y = 0.0
		var along: float = gap.dot(way)
		if along > -0.5 and along < _CUT_REACH and (gap - way * along).length() < _CUT_WIDTH:
			fell(index, way)


func _get_transform(index: int) -> Transform3D:
	var size: float = places[index].y
	return Transform3D(Basis(Vector3.UP, index * 2.4).scaled(Vector3(size, size, size)), get_foot(index))


func _get_square(place: Vector3) -> Vector2i:
	return Vector2i(floori(place.x / _LOOKUP), floori(place.z / _LOOKUP))


func _note_place(index: int) -> void:
	var square: Vector2i = _get_square(places[index])
	if not _lookup.has(square):
		_lookup[square] = PackedInt32Array()
	_lookup[square].append(index)


func _add_body(index: int) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = LAYER
	body.collision_mask = 0
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = _shape
	collider.position.y = TreeShapes.HEIGHT * 0.5
	body.add_child(collider)
	body.position = get_foot(index)
	add_child(body)
	_bodies[index] = body


## Sorts the trees into groups and makes the batches of each.
func _draw_patches() -> void:
	var members: Dictionary = {}
	_group_of.resize(places.size())
	_slot_of.resize(places.size())
	for index in places.size():
		var key: Vector3i = Vector3i(floori(places[index].x / _PATCH), TreeShapes.kind_at(places[index]), floori(places[index].z / _PATCH))
		if not members.has(key):
			members[key] = PackedInt32Array()
		_slot_of[index] = members[key].size()
		members[key].append(index)
	for key: Vector3i in members:
		var indices: PackedInt32Array = members[key]
		for index in indices:
			_group_of[index] = _near.size()
		_add_group(key.y as TreeShapes.Kind, indices, Vector3((key.x + 0.5) * _PATCH, 0.0, (key.z + 0.5) * _PATCH))


func _add_group(kind: TreeShapes.Kind, indices: PackedInt32Array, middle: Vector3) -> void:
	var near: MultiMesh = _make_batch(_make_tree(kind, false), indices, true)
	var far: MultiMesh = _make_batch(_make_tree(kind, true), indices, true)
	var stumps: MultiMesh = _make_batch(TreeShapes.make_stump(), indices, false)
	_near.append(near)
	_far.append(far)
	_stumps.append(stumps)
	# The shadow of a near tree is drawn with the leaves of a far one.
	_show(near, middle, 0.0, _NEAR_UNTIL, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_show(far, middle, 0.0, _NEAR_UNTIL, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	_show(far, middle, _NEAR_UNTIL, _SEEN_FROM, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	_show(stumps, middle, 0.0, _SEEN_FROM * 0.5, GeometryInstance3D.SHADOW_CASTING_SETTING_ON).material_override = ForestLook.get_bark()


## The wood and the crown as one mesh.
func _make_tree(kind: TreeShapes.Kind, is_far: bool) -> ArrayMesh:
	var tree: ArrayMesh = ArrayMesh.new()
	tree.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, TreeShapes.make_wood(kind).surface_get_arrays(0))
	tree.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, TreeShapes.make_crown(kind, is_far).surface_get_arrays(0))
	tree.surface_set_material(0, ForestLook.get_bark())
	tree.surface_set_material(1, ForestLook.get_leaves(not is_far))
	return tree


func _make_batch(mesh: ArrayMesh, indices: PackedInt32Array, is_shown: bool) -> MultiMesh:
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = indices.size()
	for slot in indices.size():
		if is_shown:
			batch.set_instance_transform(slot, _get_transform(indices[slot]))
		else:
			batch.set_instance_transform(slot, _GONE)
	return batch


## Draws a batch while its patch is between two distances from the camera.
func _show(batch: MultiMesh, middle: Vector3, from: float, to: float, shadows: GeometryInstance3D.ShadowCastingSetting) -> MultiMeshInstance3D:
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = batch
	node.cast_shadow = shadows
	node.custom_aabb = AABB(middle - Vector3(_PATCH * 0.6, 1.0, _PATCH * 0.6), Vector3(_PATCH * 1.2, 40.0, _PATCH * 1.2))
	node.visibility_range_begin = from
	node.visibility_range_end = to
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
	return node
