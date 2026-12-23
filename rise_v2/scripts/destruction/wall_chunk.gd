class_name WallChunk
extends RigidBody3D
## One flying piece of a broken wall.
##
## Made by BreakableWall through WallChunk.launch(). Nothing places this in
## a scene by hand.
##
## While a chunk is moving fast it damages and launches the swarm enemies
## it passes through. After a few seconds it shrinks away.
##
## Chunks are on the "wall_chunk" physics layer. They collide with the
## world and with each other, not with the player.

const _CHUNK_LAYER: int = 1 << 3
const _WORLD_MASK: int = 1
## The most chunks alive at once. Extra chunks vanish straight away.
const MAX_LIVE: int = 160
const GROUP: String = "wall_chunks"

static var live_count: int = 0

@export var lifetime: float = 7.0
@export var fade_time: float = 0.6
## A chunk slower than this is harmless.
@export var harmful_speed: float = 5.0
@export var damage: float = 40.0

var _age: float = 0.0
var _mesh: MeshInstance3D
var _hit: HitInfo = HitInfo.new()
var _reach: float = 0.8
var _horde: HordeSim


## Turns a wall's chunk mesh into a flying chunk, thrown away from `origin`.
static func launch(mesh: MeshInstance3D, origin: Vector3, force: float, chunk_damage: float = 40.0) -> void:
	var start: Transform3D = mesh.global_transform
	var level: Node = Level.of(mesh)
	mesh.get_parent().remove_child(mesh)
	if live_count >= MAX_LIVE:
		mesh.queue_free()
		return

	var chunk: WallChunk = WallChunk.new()
	chunk.damage = chunk_damage
	chunk._adopt(mesh)
	level.add_child(chunk)
	chunk.global_transform = start
	chunk.reset_physics_interpolation()

	var away: Vector3 = start.origin - origin
	away.y = 0.0
	if away.length_squared() < 0.0001:
		away = Vector3.FORWARD
	var throw: Vector3 = away.normalized() * force * randf_range(0.5, 1.1) + Vector3.UP * randf_range(1.0, 5.0)
	chunk.linear_velocity = throw
	chunk.angular_velocity = Vector3(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0), randf_range(-5.0, 5.0))


func _enter_tree() -> void:
	live_count += 1


func _exit_tree() -> void:
	live_count -= 1


func _ready() -> void:
	add_to_group(GROUP)
	_horde = HordeSim.find(self)
	_hit.kind = HitInfo.Kind.BLUNT
	_hit.damage = damage
	_hit.source = &"wall_chunks"


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	if _age > lifetime - fade_time:
		_mesh.scale = Vector3.ONE * ((lifetime - _age) / fade_time)
	_hurt_enemies()


func _hurt_enemies() -> void:
	var speed: float = linear_velocity.length()
	if _horde == null or speed < harmful_speed:
		return
	var direction: Vector3 = Vector3(linear_velocity.x, 0.0, linear_velocity.z).normalized()
	_hit.force = speed * 0.8
	for index in _horde.query_circle(global_position, _reach):
		# Chunks fly over or under enemies that are not at their height.
		if absf(_horde.get_agent_position(index).y + 0.9 - global_position.y) < 1.4:
			_horde.damage_agent(index, _hit, direction)


func _adopt(mesh: MeshInstance3D) -> void:
	var box_mesh: BoxMesh = mesh.mesh as BoxMesh
	var box: BoxShape3D = BoxShape3D.new()
	box.size = box_mesh.size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = box
	add_child(collider)

	mesh.transform = Transform3D.IDENTITY
	add_child(mesh)
	_mesh = mesh
	_reach = maxf(box_mesh.size.x, box_mesh.size.z) * 0.5 + 0.4
	mass = 30.0
	collision_layer = _CHUNK_LAYER
	collision_mask = _WORLD_MASK | _CHUNK_LAYER
