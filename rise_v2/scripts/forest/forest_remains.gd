class_name ForestRemains
extends Node3D
## What is left on the ground of everything that broke: flat rubble and the
## logs of fallen trees. It stays until the floor ends, so that the forest
## shows where the player has been. Nobody bumps into it.
##
##   ForestRemains.scatter(self, place, 3.0, 12)
##
## Drawn in two batches. When one is full, the oldest pieces make room.

const GROUP: String = "forest_remains"
const _MOST_RUBBLE: int = 420
const _MOST_LOGS: int = 90
## How deep a log lies in the ground.
const _LOG_DEPTH: float = 0.3
const _GONE: Transform3D = Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0.0, -50.0, 0.0))

@export var ground: GroundHeights

var rubble_count: int = 0
var log_count: int = 0

var _rubble: MultiMesh
var _logs: MultiMesh


static func find(node: Node) -> ForestRemains:
	return node.get_tree().get_first_node_in_group(GROUP) as ForestRemains


## Leaves `count` flat pieces of rock within `width` meters around a place.
static func scatter(source: Node, place: Vector3, width: float, count: int) -> void:
	var remains: ForestRemains = find(source)
	if remains == null:
		return
	for n in count:
		var out: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * width * 0.5
		remains._add_piece(place + Vector3(out.x, 0.0, out.y))


## Leaves the trunk of a tree where it fell.
static func lay_log(source: Node, trunk: Transform3D) -> void:
	var remains: ForestRemains = find(source)
	if remains == null:
		return
	trunk.origin.y -= _LOG_DEPTH
	remains._logs.set_instance_transform(remains.log_count % _MOST_LOGS, trunk)
	remains.log_count += 1


func _ready() -> void:
	add_to_group(GROUP)
	_rubble = _add_batch(RockShapes.get_shard(), ForestLook.get_rock(), _MOST_RUBBLE)
	_logs = _add_batch(TreeShapes.make_trunk(), ForestLook.get_bark(), _MOST_LOGS)


func _add_piece(place: Vector3) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null and horde.nav.is_water_at(place):
		return
	var size: float = randf_range(0.35, 1.0)
	var up: Vector3 = ground.get_normal(place)
	var lying: Basis = Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, randf() * TAU)
	var piece: Transform3D = Transform3D(lying * Basis.from_scale(Vector3(size, size * 0.38, size * 0.8)), ground.put(place))
	_rubble.set_instance_transform(rubble_count % _MOST_RUBBLE, piece)
	rubble_count += 1


func _add_batch(mesh: Mesh, material: Material, most: int) -> MultiMesh:
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = most
	for n in most:
		batch.set_instance_transform(n, _GONE)
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-130.0, -4.0, -130.0), Vector3(260.0, 30.0, 260.0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
	return batch
