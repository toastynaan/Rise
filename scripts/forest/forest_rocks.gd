class_name ForestRocks
extends StaticBody3D
## The rocks of the forest: cliffs around the map and walls around some of
## the places. Those that block the way break too, but only at BREAK_FORCE,
## which is for builds near the end of a run. They have no cracks, because
## before that nothing breaks them.
##
## `places` has one entry per rock: x and z are its middle and y is its
## width. With `is_solid` each one also blocks the way, as a box of whole
## grid cells. Filled by tools/build_forest.gd.

const _HEIGHT_SHARE: float = 1.45
## The box is a little smaller than the rock you see.
const _BOX_HEIGHT: float = 7.0
const BREAK_FORCE: float = 40.0
const _GONE: Transform3D = Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0.0, -50.0, 0.0))

@export var places: PackedVector3Array = PackedVector3Array()
@export var is_solid: bool = true
@export var ground: GroundHeights


var _batch: MultiMesh
## One for each place. Null once the rock is gone.
var _colliders: Array[CollisionShape3D] = []


func _ready() -> void:
	_draw()
	if is_solid:
		add_to_group(BreakableWall.WALL_GROUP)
		for place in places:
			_add_box(place)


## Called by Destruction.blast().
func try_break(origin: Vector3, radius: float, force: float) -> bool:
	if force < BREAK_FORCE:
		return false
	var count: int = 0
	for n in places.size():
		var gap: float = Vector2(places[n].x - origin.x, places[n].z - origin.z).length()
		if _colliders[n] != null and gap < radius + places[n].y * 0.5:
			_break(n)
			count += 1
	return count > 0


func _break(n: int) -> void:
	var foot: Vector3 = ground.put(places[n])
	var width: float = places[n].y
	_colliders[n].queue_free()
	_colliders[n] = null
	_batch.set_instance_transform(n, _GONE)
	RockPieces.throw(self, foot + Vector3.UP * 1.5, width * 0.6, 8)
	ForestRemains.scatter(self, foot, width * 1.6, 6)
	DustClouds.puff(self, foot + Vector3.UP * 1.5, 2.0, Color(0.74, 0.66, 0.52))
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"impact")
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.nav.queue_resample(AABB(foot - Vector3(width, 0.0, width) * 0.5, Vector3(width, _BOX_HEIGHT, width)))


func _draw() -> void:
	var batch: MultiMesh = MultiMesh.new()
	_batch = batch
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = RockShapes.get_cliff()
	batch.instance_count = places.size()
	for n in places.size():
		var width: float = places[n].y * 1.45
		var turn: Basis = Basis(Vector3.UP, n * 1.9)
		var height: float = width * _HEIGHT_SHARE * (0.8 + 0.4 * absf(sin(n * 3.7)))
		batch.set_instance_transform(n, Transform3D(turn.scaled(Vector3(width, height, width)), ground.put(places[n])))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = ForestLook.get_rock()
	add_child(node)


func _add_box(place: Vector3) -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(place.y, _BOX_HEIGHT, place.y)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = box
	collider.position = ground.put(place) + Vector3.UP * _BOX_HEIGHT * 0.5
	add_child(collider)
	_colliders.append(collider)
