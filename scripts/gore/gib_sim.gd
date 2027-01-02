class_name GibSim
extends Node3D
## The "cheap" death tier: bodies and body halves thrown along an arc.
##
## Add as a child of Gore, named "Gibs".
##
## Nothing here uses the physics engine. Each piece is a few numbers: a
## position, a speed and a spin. This script moves them with simple
## arithmetic and draws each kind of piece in one batch. Hundreds can fly
## at once.
##
## A piece bounces once, comes to rest, then shrinks away.
##
## Each kind of body has its own batches, made by prepare() when the level
## starts. The pieces have the shapes of whoever died. See BodyKind.

signal piece_landed(position: Vector3, body_scale: float, blood: Color)
## A flying piece let a drop fall.
signal piece_dripped(position: Vector3, body_scale: float, blood: Color)

## CARRIED is what the body held in its hand or wore.
enum Piece { WHOLE, UPPER, LOWER, ARM, LEG, HEAD, CARRIED }

const _PIECE_COUNT: int = 7
## Floats per piece in a MultiMesh buffer.
const _STRIDE: int = 20
## The parts of each piece, in the order of Piece. CARRIED has none.
const _PIECE_PARTS: Array[Array] = [
	MannequinSpec.ALL_PARTS, MannequinSpec.UPPER_PARTS, MannequinSpec.LOWER_PARTS,
	[MannequinSpec.Part.ARM_LEFT], [MannequinSpec.Part.LEG_LEFT], [MannequinSpec.Part.HEAD],
]
## The middle of the first three pieces, measured from the feet. Pieces spin
## around it. The others are single parts, which have a middle of their own.
const _BIG_ORIGINS: Array[Vector3] = [Vector3(0.0, 0.9, 0.0), Vector3(0.0, 1.35, 0.0), Vector3(0.0, 0.5, 0.0)]
## How high a resting piece's middle sits above the floor.
const _REST_HEIGHT: float = 0.2
## How much blood is on a piece, from 0 to 1.
const _BLOODY: float = 0.55

@export var max_pieces: int = 420
## How fast a flying body falls, in m/s^2. Code that predicts where a body
## lands (thrown enemies, launched bodies) reads it from here.
const GRAVITY: float = 24.0
## Share of speed kept after the bounce.
@export var bounce: float = 0.3
@export var rest_time: float = 6.0
@export var shrink_time: float = 0.4

var _count: int = 0
var _positions: PackedVector3Array = PackedVector3Array()
var _velocities: PackedVector3Array = PackedVector3Array()
var _axes: PackedVector3Array = PackedVector3Array()
var _angles: PackedFloat32Array = PackedFloat32Array()
var _spins: PackedFloat32Array = PackedFloat32Array()
## Which batch draws the piece: the number of its body x _PIECE_COUNT + its
## Piece.
var _slots: PackedInt32Array = PackedInt32Array()
var _scales: PackedFloat32Array = PackedFloat32Array()
var _tints: PackedColorArray = PackedColorArray()
## Limbs the piece lacks, one bit per MannequinSpec.Part.
var _missing: PackedInt32Array = PackedInt32Array()
## The hole in the chest of a whole body. See DeathInfo.get_bore_turn().
var _holes: PackedFloat32Array = PackedFloat32Array()
## Seconds until a flying piece drips again.
var _drips: PackedFloat32Array = PackedFloat32Array()
## -1 while flying, 0 after the bounce, then seconds spent resting.
var _rest_ages: PackedFloat32Array = PackedFloat32Array()
var _bodies: Array[BodyKind] = []
## One of each for every slot. A slot that no body needs is null.
var _batches: Array[MultiMesh] = []
var _origins: Array[Vector3] = []
var _buffers: Array[PackedFloat32Array] = []
var _written: PackedInt32Array = PackedInt32Array()
var _nav: NavGrid


func _ready() -> void:
	for array: Variant in [_positions, _velocities, _axes, _angles, _spins, _slots, _scales, _tints, _missing, _holes, _drips, _rest_ages]:
		array.resize(max_pieces)
	prepare(BodyKind.plain())


func _process(delta: float) -> void:
	_written.fill(0)
	var i: int = 0
	while i < _count:
		if _update_piece(i, delta):
			_write_piece(i)
			i += 1
		else:
			_remove(i)
	for slot in _batches.size():
		if _batches[slot] == null:
			continue
		if _written[slot] > 0:
			_batches[slot].buffer = _buffers[slot]
		_batches[slot].visible_instance_count = _written[slot]


## Makes the batches of one kind of body. Making them takes a few
## milliseconds, so it is done before the first one dies.
func prepare(kind: BodyKind) -> void:
	if kind in _bodies:
		return
	_bodies.append(kind)
	for piece in Piece.CARRIED:
		var origin: Vector3
		if piece < _BIG_ORIGINS.size():
			origin = _BIG_ORIGINS[piece]
		else:
			origin = kind.get_center(_PIECE_PARTS[piece][0])
		var parts: Array[int] = []
		parts.assign(_PIECE_PARTS[piece])
		_add_batch(kind, MannequinMesh.build(parts, origin, kind), origin, piece == Piece.WHOLE)
	if kind.has_carried():
		_add_batch(kind, MannequinMesh.build_carried(kind), kind.get_carried_center())
	else:
		_batches.append(null)
		_origins.append(Vector3.ZERO)
		_buffers.append(PackedFloat32Array())
	_written.resize(_batches.size())


func get_count() -> int:
	return _count


func has_room(pieces: int) -> bool:
	return _count + pieces <= max_pieces


## Throws one piece of the body described by `death`.
func add(piece: Piece, death: DeathInfo, velocity: Vector3) -> void:
	if _count >= max_pieces:
		return
	var body: BodyKind = BodyKind.of(death.type)
	prepare(body)
	var slot: int = _bodies.find(body) * _PIECE_COUNT + piece
	if _batches[slot] == null:
		return
	var i: int = _count
	_count += 1
	var facing: Basis = Basis(Vector3.UP, death.yaw)
	_positions[i] = death.position + facing * (_origins[slot] * death.body_scale)
	_velocities[i] = velocity
	_axes[i] = Vector3(randf_range(-1.0, 1.0), randf_range(-0.3, 0.3), randf_range(-1.0, 1.0)).normalized()
	_angles[i] = 0.0
	_spins[i] = randf_range(5.0, 12.0)
	_slots[i] = slot
	_scales[i] = death.body_scale
	# MultiMesh colours need converting for display. See HordeRenderer.
	_tints[i] = death.tint.srgb_to_linear()
	_missing[i] = death.missing
	if piece == Piece.CARRIED:
		_missing[i] = 0
	_holes[i] = death.get_bore_turn() if piece == Piece.WHOLE else 0.0
	_drips[i] = randf_range(0.05, 0.15)
	_rest_ages[i] = -1.0


## Moves one piece. Returns false when the piece is finished.
func _update_piece(i: int, delta: float) -> bool:
	var rest_age: float = _rest_ages[i]
	if rest_age > 0.0:
		_rest_ages[i] = rest_age + delta
		return rest_age < rest_time + shrink_time

	var velocity: Vector3 = _velocities[i]
	velocity.y -= GRAVITY * delta
	var position: Vector3 = _positions[i] + velocity * delta
	_angles[i] += _spins[i] * delta
	var piece: int = _slots[i] % _PIECE_COUNT
	if piece != Piece.WHOLE and piece != Piece.CARRIED:
		_drips[i] -= delta
		if _drips[i] <= 0.0:
			_drips[i] = 0.12
			piece_dripped.emit(position, _scales[i], _get_blood(i))
	# A piece that meets a wall drops down it.
	if _nav != null and not _nav.is_walkable_at(position) and _nav.is_walkable_at(_positions[i]):
		velocity = Vector3(-velocity.x * 0.2, velocity.y, -velocity.z * 0.2)
		position = _positions[i]

	var floor_height: float = _get_floor_height(position) + _REST_HEIGHT * _scales[i]
	if position.y <= floor_height and velocity.y < 0.0:
		position.y = floor_height
		piece_landed.emit(position, _scales[i], _get_blood(i))
		if rest_age < 0.0 and velocity.y < -4.0:
			# First landing: bounce.
			velocity = Vector3(velocity.x * 0.5, -velocity.y * bounce, velocity.z * 0.5)
			_spins[i] *= 0.5
			_rest_ages[i] = 0.0
		else:
			velocity = Vector3.ZERO
			_spins[i] = 0.0
			_rest_ages[i] = 0.001
	_velocities[i] = velocity
	_positions[i] = position
	return true


@warning_ignore("integer_division")
func _get_blood(i: int) -> Color:
	return _bodies[_slots[i] / _PIECE_COUNT].blood


func _write_piece(i: int) -> void:
	var slot: int = _slots[i]
	var size: float = _scales[i]
	var rest_age: float = _rest_ages[i]
	if rest_age > rest_time:
		size *= clampf(1.0 - (rest_age - rest_time) / shrink_time, 0.0, 1.0)
	var basis: Basis = Basis(_axes[i], _angles[i]).scaled(Vector3.ONE * size)
	var position: Vector3 = _positions[i]
	var tint: Color = _tints[i]
	var buffer: PackedFloat32Array = _buffers[slot]
	var offset: int = _written[slot] * _STRIDE
	buffer[offset] = basis.x.x
	buffer[offset + 1] = basis.y.x
	buffer[offset + 2] = basis.z.x
	buffer[offset + 3] = position.x
	buffer[offset + 4] = basis.x.y
	buffer[offset + 5] = basis.y.y
	buffer[offset + 6] = basis.z.y
	buffer[offset + 7] = position.y
	buffer[offset + 8] = basis.x.z
	buffer[offset + 9] = basis.y.z
	buffer[offset + 10] = basis.z.z
	buffer[offset + 11] = position.z
	buffer[offset + 12] = tint.r
	buffer[offset + 13] = tint.g
	buffer[offset + 14] = tint.b
	buffer[offset + 15] = _BLOODY
	if slot % _PIECE_COUNT == Piece.CARRIED:
		buffer[offset + 15] = 0.0
	buffer[offset + 16] = _holes[i]
	buffer[offset + 19] = float(_missing[i])
	_written[slot] += 1


func _remove(i: int) -> void:
	var last: int = _count - 1
	if i != last:
		for array: Variant in [_positions, _velocities, _axes, _angles, _spins, _slots, _scales, _tints, _missing, _holes, _drips, _rest_ages]:
			array[i] = array[last]
	_count = last


func _get_floor_height(position: Vector3) -> float:
	if _nav == null:
		var horde: HordeSim = HordeSim.find(self)
		if horde == null:
			return 0.0
		_nav = horde.nav
	return _nav.height_at(position)


func _add_batch(kind: BodyKind, mesh: ArrayMesh, origin: Vector3, can_have_hole: bool = false) -> void:
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = max_pieces
	batch.visible_instance_count = 0
	batch.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))
	instance.multimesh = batch
	var material: ShaderMaterial = kind.make_material(can_have_hole)
	material.set_shader_parameter("hole_middle", kind.get_center(MannequinSpec.Part.CHEST))
	material.set_shader_parameter("piece_origin", origin)
	instance.material_override = material
	add_child(instance)
	_batches.append(batch)
	_origins.append(origin)

	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(max_pieces * _STRIDE)
	_buffers.append(buffer)
