class_name BoneBits
extends Node3D
## Bones and clods of earth that fly, bounce, lie for a while and sink.
##
## Attach to a Node3D child of Army, named "Bones". Visual only.
##
## Like GibSim nothing here uses the physics engine: a bit is a few
## numbers moved along an arc. When the pool is full the oldest bit is
## reused.
##
##   army.bones.burst(place, 14, Vector3.UP * 5.0)   a skeleton falls apart
##   army.bones.dirt(place, 10)                      something digs
##   army.bones.chips(place, 6, way)                 a bone breaks

enum Bit { BONE, RIB, SKULL, CLOD }

const CAPACITY: int = 420
const _GRAVITY: float = 24.0
const _BOUNCE: float = 0.35
const _REST_TIME: float = 3.5
const _SINK_TIME: float = 0.7

var _kinds: PackedInt32Array = PackedInt32Array()
var _positions: PackedVector3Array = PackedVector3Array()
var _velocities: PackedVector3Array = PackedVector3Array()
var _axes: PackedVector3Array = PackedVector3Array()
var _angles: PackedFloat32Array = PackedFloat32Array()
var _spins: PackedFloat32Array = PackedFloat32Array()
var _sizes: PackedFloat32Array = PackedFloat32Array()
## The floor under each bit, looked up again while it flies.
var _floors: PackedFloat32Array = PackedFloat32Array()
## Seconds it has lain still. Below 0 it is in the air.
var _rests: PackedFloat32Array = PackedFloat32Array()
var _count: int = 0
var _next: int = 0
var _batches: Array[MultiMesh] = []
var _nav: NavGrid


func _ready() -> void:
	for array: Variant in [_kinds, _positions, _velocities, _axes, _angles, _spins, _sizes, _floors, _rests]:
		array.resize(CAPACITY)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/bone_prop.gdshader")
	for mesh in [BoneShapes.make_bone(), BoneShapes.make_rib(), BoneShapes.make_skull(), BoneShapes.make_clod()]:
		_batches.append(PooledBatch.add_to(self, mesh, material, CAPACITY, true))


func get_count() -> int:
	return _count


## A skeleton comes apart: `amount` bones fly off with `velocity`, spread
## out, and one skull.
func burst(place: Vector3, amount: int, velocity: Vector3, size: float = 1.0) -> void:
	for n in amount:
		var kind: Bit = Bit.BONE if n % 3 != 1 else Bit.RIB
		if n == 0:
			kind = Bit.SKULL
		var spread: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 1.0), randf_range(-1.0, 1.0)) * 3.6
		_add(kind, place + Vector3(0.0, randf_range(0.2, 1.6), 0.0) * size, velocity + spread, size)


## Splinters without a skull, for a bone that breaks.
func chips(place: Vector3, amount: int, velocity: Vector3, size: float = 0.7) -> void:
	for n in amount:
		var spread: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(0.0, 1.2), randf_range(-1.0, 1.0)) * 3.2
		_add(Bit.BONE if n % 2 == 0 else Bit.RIB, place, velocity * randf_range(0.3, 1.0) + spread, size * randf_range(0.6, 1.1))


## Earth thrown up from a hole.
func dirt(place: Vector3, amount: int, power: float = 4.5, spread: float = 0.5) -> void:
	for n in amount:
		var angle: float = randf() * TAU
		var side: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		_add(Bit.CLOD, place + side * spread * randf(), side * randf_range(0.6, 2.6) + Vector3.UP * randf_range(0.5, 1.0) * power, randf_range(0.6, 1.5))


## Bones that fall from the sky onto a circle.
func rain(place: Vector3, radius: float, amount: int, height: float) -> void:
	for n in amount:
		var spot: Vector3 = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).limit_length(1.0) * radius
		_add(Bit.BONE if n % 4 != 0 else Bit.SKULL, place + spot + Vector3.UP * height * randf_range(0.9, 1.2), Vector3.DOWN * 9.0, 1.6 if n % 4 != 0 else 1.1)


func _process(delta: float) -> void:
	if _count == 0:
		return
	if _nav == null:
		_nav = HordeSim.find(self).nav
	var written: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
	var last_used: int = 0
	for i in _count:
		if _sizes[i] <= 0.0:
			continue
		last_used = i + 1
		var sunk: float = _move(i, delta)
		var kind: int = _kinds[i]
		var basis: Basis = Basis(_axes[i], _angles[i]).scaled(Vector3.ONE * _sizes[i])
		_batches[kind].set_instance_transform(written[kind], Transform3D(basis, _positions[i] + Vector3.DOWN * sunk))
		_batches[kind].set_instance_color(written[kind], Color(1.0, 1.0, 1.0, 0.15 if kind != Bit.CLOD else 0.0))
		written[kind] += 1
	_count = last_used
	for kind in _batches.size():
		_batches[kind].visible_instance_count = written[kind]


## Moves one bit. Returns how far it has sunk into the floor.
func _move(i: int, delta: float) -> float:
	if _rests[i] >= 0.0:
		_rests[i] += delta
		if _rests[i] > _REST_TIME + _SINK_TIME:
			_sizes[i] = 0.0
		return maxf(_rests[i] - _REST_TIME, 0.0) / _SINK_TIME * 0.3
	var velocity: Vector3 = _velocities[i]
	velocity.y -= _GRAVITY * delta
	var position: Vector3 = _positions[i] + velocity * delta
	if _nav.is_walkable_at(position):
		_floors[i] = _nav.height_at(position)
	else:
		# It met a wall and drops down it.
		velocity = Vector3(-velocity.x * 0.3, velocity.y, -velocity.z * 0.3)
		position = Vector3(_positions[i].x, position.y, _positions[i].z)
	_angles[i] += _spins[i] * delta
	var rest_height: float = _floors[i] + 0.05 * _sizes[i]
	if position.y <= rest_height and velocity.y < 0.0:
		position.y = rest_height
		if velocity.y > -3.0:
			_rests[i] = 0.0
		velocity = Vector3(velocity.x * 0.5, -velocity.y * _BOUNCE, velocity.z * 0.5)
		_spins[i] *= 0.5
	_velocities[i] = velocity
	_positions[i] = position
	return 0.0


func _add(kind: Bit, place: Vector3, velocity: Vector3, size: float) -> void:
	var i: int = _next
	_next = (_next + 1) % CAPACITY
	_count = maxi(_count, i + 1)
	_kinds[i] = kind
	_positions[i] = place
	_velocities[i] = velocity
	_axes[i] = Vector3(randf_range(-1.0, 1.0), randf_range(-0.4, 0.4), randf_range(-1.0, 1.0)).normalized()
	_angles[i] = randf() * TAU
	_spins[i] = randf_range(6.0, 16.0)
	_sizes[i] = size
	_floors[i] = place.y - 3.0
	_rests[i] = -1.0

