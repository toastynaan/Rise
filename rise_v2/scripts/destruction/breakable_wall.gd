class_name BreakableWall
extends StaticBody3D
## A wall section that shatters into chunks when it is hit hard enough.
##
## Attach to a StaticBody3D on the "world" physics layer. The node's origin
## is the middle of the wall's base. See scenes/props/breakable_wall.tscn.
##
## Until it breaks, the wall is one solid collider and a grid of chunk
## meshes that look like a single wall. When it breaks, the collider goes,
## every chunk becomes a flying WallChunk, and the nav grid is told so the
## horde can walk through the gap.
##
## Attacks do not call this directly. They call Destruction.blast().

signal broken

const WALL_GROUP: String = "breakable"

## Width (X), height (Y) and thickness (Z) of the wall, in meters.
@export var size: Vector3 = Vector3(6.0, 4.0, 1.5)
## How many chunks along each side.
@export var chunks: Vector3i = Vector3i(4, 3, 1)
## A blast weaker than this does nothing to the wall.
@export var break_force: float = 14.0
@export var color: Color = Color(0.62, 0.56, 0.47)

var _is_broken: bool = false
var _collider: CollisionShape3D
var _chunk_meshes: Array[MeshInstance3D] = []
var _material: StandardMaterial3D = StandardMaterial3D.new()


func _ready() -> void:
	add_to_group(WALL_GROUP)
	_material.albedo_color = color
	_material.roughness = 0.95

	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	_collider = CollisionShape3D.new()
	_collider.shape = box
	_collider.position = Vector3(0.0, size.y * 0.5, 0.0)
	add_child(_collider)
	_build_chunk_meshes()


func is_broken() -> bool:
	return _is_broken


## Breaks the wall if a blast at `origin` reaches it with enough force.
func try_break(origin: Vector3, radius: float, force: float) -> bool:
	if _is_broken or force < break_force:
		return false
	if _distance_to(origin) > radius:
		return false
	_break_apart(origin, force)
	return true


## Distance from a point to the nearest point of the wall.
func _distance_to(point: Vector3) -> float:
	var local: Vector3 = to_local(point)
	var half: Vector3 = size * 0.5
	var nearest: Vector3 = Vector3(
		clampf(local.x, -half.x, half.x),
		clampf(local.y, 0.0, size.y),
		clampf(local.z, -half.z, half.z))
	return local.distance_to(nearest)


func _break_apart(origin: Vector3, force: float) -> void:
	_is_broken = true
	_collider.set_deferred("disabled", true)
	collision_layer = 0
	for mesh in _chunk_meshes:
		WallChunk.launch(mesh, origin, force)
	_chunk_meshes.clear()

	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.nav.queue_resample(_get_world_bounds())
	Sfx.play(&"impact")
	broken.emit()


func _get_world_bounds() -> AABB:
	var local: AABB = AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size)
	return global_transform * local


func _build_chunk_meshes() -> void:
	var chunk_size: Vector3 = Vector3(size.x / chunks.x, size.y / chunks.y, size.z / chunks.z)
	var box: BoxMesh = BoxMesh.new()
	# Slightly small, so thin dark lines show where the wall will crack.
	box.size = chunk_size * 0.97
	box.material = _material
	var first: Vector3 = Vector3(-size.x * 0.5, 0.0, -size.z * 0.5) + chunk_size * 0.5

	for x in chunks.x:
		for y in chunks.y:
			for z in chunks.z:
				var mesh: MeshInstance3D = MeshInstance3D.new()
				mesh.mesh = box
				mesh.position = first + Vector3(x * chunk_size.x, y * chunk_size.y, z * chunk_size.z)
				add_child(mesh)
				_chunk_meshes.append(mesh)
