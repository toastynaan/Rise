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
## The forest's rocks and ruins are BreakableRock and RuinColumn, which look
## and break differently.
##
## Attacks do not call this directly. They call Destruction.blast().

signal broken

const STONE_SHADER: Shader = preload("res://shaders/stone.gdshader")
const WALL_GROUP: String = "breakable"

## Width (X), height (Y) and thickness (Z) of the wall, in meters.
@export var size: Vector3 = Vector3(6.0, 4.0, 1.5)
## How many chunks along each side.
@export var chunks: Vector3i = Vector3i(6, 5, 1)
## A blast weaker than this does nothing to the wall.
@export var break_force: float = 14.0
@export var color: Color = Color(0.52, 0.45, 0.36)
## Width and height of the pattern on its faces, in meters.
@export var brick_size: Vector2 = Vector2(1.0, 0.5)
## How cracked it looks, from 0 to 1. Cracks tell the player it can break.
@export var cracks: float = 1.0
## Damage each flying chunk deals.
@export var chunk_damage: float = 40.0

var _is_broken: bool = false
var _collider: CollisionShape3D
var _chunk_meshes: Array[MeshInstance3D] = []
var _material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	add_to_group(WALL_GROUP)
	_material.shader = STONE_SHADER
	_material.set_shader_parameter("stone_color", color)
	_material.set_shader_parameter("mortar_color", color.darkened(0.8))
	_material.set_shader_parameter("brick_size", brick_size)
	_material.set_shader_parameter("slab_size", brick_size)
	_material.set_shader_parameter("cracks", cracks)
	_material.set_shader_parameter("gap", minf(brick_size.y * 0.045, 0.022))
	_material.set_shader_parameter("stain", 0.0)
	_material.set_shader_parameter("follow_mesh", true)

	_add_collider()
	_build_chunk_meshes()


func _add_collider() -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	_collider = CollisionShape3D.new()
	_collider.shape = box
	_collider.position = Vector3(0.0, size.y * 0.5, 0.0)
	add_child(_collider)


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
	_throw_pieces(origin, force)

	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.nav.queue_resample(_get_world_bounds())
	var middle: Vector3 = to_global(Vector3(0.0, size.y * 0.4, 0.0))
	DustClouds.puff(self, middle, clampf(size.length() * 0.35, 0.6, 2.4), _get_dust_color())
	GameEvents.camera_shake_requested.emit(clampf(size.length() * 0.05, 0.05, 0.35))
	Sfx.play(&"impact")
	broken.emit()


## Override for something that is not made of `color`.
func _get_dust_color() -> Color:
	return color.lightened(0.2)


func _throw_pieces(origin: Vector3, force: float) -> void:
	for mesh in _chunk_meshes:
		WallChunk.launch(mesh, origin, force, chunk_damage)
	_chunk_meshes.clear()


func _get_world_bounds() -> AABB:
	var local: AABB = AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size)
	return global_transform * local


func _build_chunk_meshes() -> void:
	var chunk_size: Vector3 = Vector3(size.x / chunks.x, size.y / chunks.y, size.z / chunks.z)
	var box: BoxMesh = BoxMesh.new()
	# Slightly small, so thin dark lines show where the wall will crack.
	box.size = chunk_size * 0.985
	box.material = _material
	var first: Vector3 = Vector3(-size.x * 0.5, 0.0, -size.z * 0.5) + chunk_size * 0.5

	for x in chunks.x:
		for y in chunks.y:
			for z in chunks.z:
				var mesh: MeshInstance3D = MeshInstance3D.new()
				mesh.mesh = box
				mesh.position = first + Vector3(x * chunk_size.x, y * chunk_size.y, z * chunk_size.z)
				add_child(mesh)
				mesh.set_instance_shader_parameter("chunk_offset", mesh.position)
				_chunk_meshes.append(mesh)
