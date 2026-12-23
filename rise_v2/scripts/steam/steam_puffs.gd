class_name SteamPuffs
extends Node3D
## Every puff of steam in the level, drawn in one batch. Visual only.
##
##   SteamPuffs.add(self, place, velocity, size, seconds, strength)
##   SteamPuffs.jet(self, place, velocity, size, seconds)   a scalding streak
##   SteamPuffs.burst(self, place, radius)    a ball of steam bursts outward
##   SteamPuffs.ring(self, place, radius)     a few along a moving front
##   SteamPuffs.thin(self, place, radius)     the puffs there fade at once
##
## `strength` is how thick it is, 0 to 1. Puffs are see-through and fade
## close to the camera, so they never hide the crowd. When CAPACITY are in
## the air the oldest makes room.

const CAPACITY: int = 380
const _GROUP: String = "steam_puffs"
const _SHADER: Shader = preload("res://shaders/steam_card.gdshader")
const _STRIDE: int = 16
const _DRAG: float = 2.6
const _BURST_PUFFS: int = 8
const _RING_PUFFS: int = 5

var _places: PackedVector3Array = PackedVector3Array()
var _velocities: PackedVector3Array = PackedVector3Array()
var _ages: PackedFloat32Array = PackedFloat32Array()
var _lives: PackedFloat32Array = PackedFloat32Array()
var _sizes: PackedFloat32Array = PackedFloat32Array()
var _strengths: PackedFloat32Array = PackedFloat32Array()
## 1 for a streak that points the way it flies.
var _streaks: PackedByteArray = PackedByteArray()
var _next: int = 0
var _batch: MultiMesh
var _buffer: PackedFloat32Array = PackedFloat32Array()


static func add(source: Node, place: Vector3, velocity: Vector3, size: float, seconds: float, strength: float) -> void:
	_find(source)._put(place, velocity, size, seconds, strength, false)


static func jet(source: Node, place: Vector3, velocity: Vector3, size: float, seconds: float) -> void:
	_find(source)._put(place, velocity, size, seconds, 1.0, true)


static func burst(source: Node, place: Vector3, radius: float) -> void:
	var puffs: SteamPuffs = _find(source)
	var turn: float = randf() * TAU
	for n in _BURST_PUFFS:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * n / _BURST_PUFFS)
		puffs._put(place + way * 0.3 + Vector3.UP * randf_range(0.3, 1.1), way * radius * _DRAG * 0.8 + Vector3.UP * randf_range(0.2, 1.8), radius * randf_range(0.5, 0.8), randf_range(0.6, 0.95), 1.0, false)


static func ring(source: Node, place: Vector3, radius: float) -> void:
	var puffs: SteamPuffs = _find(source)
	for n in _RING_PUFFS:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		puffs._put(place + way * radius + Vector3.UP * randf_range(0.2, 0.9), way * 3.0 + Vector3.UP * 0.6, randf_range(1.1, 1.9), randf_range(0.6, 1.0), 0.7, false)


static func thin(source: Node, place: Vector3, radius: float) -> void:
	var puffs: SteamPuffs = _find(source)
	for n in CAPACITY:
		if puffs._ages[n] == INF or Vector2(puffs._places[n].x - place.x, puffs._places[n].z - place.z).length() > radius:
			continue
		# It jumps to the end of its life at the thickness it has now.
		var share: float = maxf(puffs._ages[n] / puffs._lives[n], 0.6)
		puffs._lives[n] = 0.6
		puffs._ages[n] = share * 0.6


static func _find(source: Node) -> SteamPuffs:
	var puffs: SteamPuffs = source.get_tree().get_first_node_in_group(_GROUP) as SteamPuffs
	if puffs == null:
		puffs = SteamPuffs.new()
		Level.of(source).add_child(puffs)
	return puffs


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_places.resize(CAPACITY)
	_velocities.resize(CAPACITY)
	_ages.resize(CAPACITY)
	_ages.fill(INF)
	_lives.resize(CAPACITY)
	_sizes.resize(CAPACITY)
	_strengths.resize(CAPACITY)
	_streaks.resize(CAPACITY)
	_buffer.resize(CAPACITY * _STRIDE)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	_batch = MultiMesh.new()
	_batch.transform_format = MultiMesh.TRANSFORM_3D
	_batch.use_custom_data = true
	_batch.mesh = QuadMesh.new()
	_batch.instance_count = CAPACITY
	_batch.visible_instance_count = 0
	_batch.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.multimesh = _batch
	instance.material_override = material
	instance.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _put(place: Vector3, velocity: Vector3, size: float, seconds: float, strength: float, is_streak: bool) -> void:
	_places[_next] = place
	_velocities[_next] = velocity
	_ages[_next] = 0.0
	_lives[_next] = seconds
	_sizes[_next] = size
	_strengths[_next] = strength
	_streaks[_next] = int(is_streak)
	_next = (_next + 1) % CAPACITY


func _process(delta: float) -> void:
	var keep: float = exp(-_DRAG * delta)
	var shown: int = 0
	for n in CAPACITY:
		if _ages[n] == INF:
			continue
		_ages[n] += delta
		var share: float = _ages[n] / _lives[n]
		if share >= 1.0:
			_ages[n] = INF
			continue
		var velocity: Vector3 = _velocities[n]
		if _streaks[n] == 0:
			velocity *= keep
			_velocities[n] = velocity
		_places[n] += velocity * delta
		_write(shown, n, share)
		shown += 1
	if shown > 0:
		_batch.buffer = _buffer
	_batch.visible_instance_count = shown


## The second axis is the way a streak points. The third says it is one.
func _write(slot: int, n: int, share: float) -> void:
	var at: int = slot * _STRIDE
	var wide: float = _sizes[n] * lerpf(0.6, 1.15, sqrt(share))
	var up: Vector3 = Vector3.UP * wide
	if _streaks[n] == 1:
		up = _velocities[n].normalized() * wide * 3.2
	var place: Vector3 = _places[n]
	_buffer[at] = wide
	_buffer[at + 1] = up.x
	_buffer[at + 3] = place.x
	_buffer[at + 5] = up.y
	_buffer[at + 7] = place.y
	_buffer[at + 9] = up.z
	_buffer[at + 10] = 1.0
	_buffer[at + 11] = place.z
	_buffer[at + 12] = fmod(n * 0.371, 1.0)
	_buffer[at + 13] = share
	_buffer[at + 14] = _strengths[n]
	_buffer[at + 15] = float(_streaks[n])
