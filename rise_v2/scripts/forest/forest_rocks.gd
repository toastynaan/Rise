class_name ForestRocks
extends StaticBody3D
## The rocks of the forest: cliffs around the map and walls around some of
## the places. They never break.
##
## `places` has one entry per rock: x and z are its middle and y is its
## width. With `is_solid` each one also blocks the way, as a box of whole
## grid cells. Filled by tools/build_forest.gd.

const _HEIGHT_SHARE: float = 1.7
## The box is a little smaller than the rock you see.
const _BOX_HEIGHT: float = 7.0

@export var places: PackedVector3Array = PackedVector3Array()
@export var is_solid: bool = true
@export var ground: GroundHeights


func _ready() -> void:
	_draw()
	if is_solid:
		for place in places:
			_add_box(place)


func _draw() -> void:
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = RockShapes.get_lump()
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
