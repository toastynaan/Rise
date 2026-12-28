class_name HordeRenderer
extends MultiMeshInstance3D
## Draws every swarm enemy, in one batch for each kind of body.
##
## Attach to a MultiMeshInstance3D child of Horde, named "Renderer". It draws
## the plain mannequins itself and makes a child for every other BodyKind in
## the roster. The parent must have `agents` (HordeAgents), `enemy_types` and
## `max_agents`.
##
## The simulation runs at the physics rate. This script runs every rendered
## frame and places each body between its last two simulated positions, so
## movement stays smooth at any frame rate.
##
## Making a batch takes a few milliseconds. Those of the floor's own enemies
## are made at the start, see FloorCast. Any other is made when the first of
## its kind appears.
##
## Per enemy it sends a transform, a tint and four numbers. The body shader
## does the rest. See shaders/body.gdshaderinc.
##
## An enemy near the player raises its arm on the way in and brings it down
## when it hurts them. That is only shown here: HordeSteering decides when it
## hurts. One that flies through the air kicks and flails.
##
## A body that leans (thrown, on its back, crawling) is turned around its
## middle, and a lost limb is hidden. See HordeBodies.
##
## An enemy with a status effect is drawn in that status's colour. A
## Burning one keeps its own colour and turns to coal in the shader. A
## Chilled or Frozen one is covered in ice there. See IceRules. ShockView
## draws the charge on a Shocked one. A Marked one has a pale outline and a
## Fading one is grey, both in the shader. See MarkRules.

## Floats per enemy: 12 for the transform, 4 colour, 4 custom.
const _STRIDE: int = 20
## How far an enemy's colour moves toward its status's colour.
const _STATUS_BLEND: float = 0.6
const _OWN_LOOKS: int = 1 << Status.Kind.BURNING | 1 << Status.Kind.BLEEDING | 1 << Status.Kind.CHILLED | 1 << Status.Kind.FROZEN | 1 << Status.Kind.SHOCKED | 1 << Status.Kind.MARKED | 1 << Status.Kind.BRANDED
## The bits above the missing limbs and open armor say how far a body has
## burned, from 0 to 15. It takes this many seconds to get there.
const _BURNT_SHIFT: int = 11
const _BURNT_TIME: float = 3.5
## An enemy starts to raise its arm this far out of its reach, in meters.
const _RAISE_FROM: float = 1.1
## Seconds it holds the arm up before a second blow, and the blow itself.
const _RAISE_TIME: float = 0.3
const _BLOW_TIME: float = 0.3
## The same as in HordeSteering: seconds between two blows, and how far from
## its own edge an enemy reaches (the player's radius and a little).
const _ATTACK_INTERVAL: float = 0.8
const _REACH: float = 0.75
## Farther from the player than this nobody needs an arm, in meters.
const _STRIKE_RANGE: float = 2.6
## How fast the limbs of a flying body kick, in radians per second.
const _KICK_SPEED: float = 19.0

## The HordeSim or ArmySim that owns the bodies drawn here.
var _sim: Node
var _kinds: Array[BodyKind] = []
var _batches: Array[MultiMesh] = []
var _buffers: Array[PackedFloat32Array] = []
## Bodies written in each batch, in this frame.
var _written: PackedInt32Array = PackedInt32Array()
var _batch_of_type: PackedInt32Array = PackedInt32Array()
var _types: Array[EnemyType] = []
var _time: float = 0.0
var _scales: PackedFloat32Array = PackedFloat32Array()
var _tints: Array[Color] = []
var _status_tints: Array[Color] = []


func _ready() -> void:
	_sim = get_parent()
	# This script blends positions itself. The engine must not do it again.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	_add_batch(self, BodyKind.plain())
	_types.assign(_sim.get("enemy_types"))
	for type in _types:
		_batch_of_type.append(-1)
		_scales.append(type.body_scale)
		# MultiMesh colours are not converted for display the way material
		# colours are, so convert them here.
		_tints.append(type.tint.srgb_to_linear())
	_prepare()
	for color in Status.COLORS:
		_status_tints.append(color.srgb_to_linear())


func _process(delta: float) -> void:
	var agents: HordeAgents = _sim.get("agents")
	if agents == null:
		return
	_time += delta
	_written.fill(0)
	var player: Vector3 = _get_player_position()
	var count: int = agents.count
	var positions: PackedVector3Array = agents.positions
	var previous: PackedVector3Array = agents.previous_positions
	var yaws: PackedFloat32Array = agents.yaws
	var type_ids: PackedInt32Array = agents.type_ids
	var phases: PackedFloat32Array = agents.walk_phases
	var flashes: PackedFloat32Array = agents.flash_times
	var flash_schools: PackedInt32Array = agents.flash_schools
	var status_flags: PackedInt32Array = agents.status_flags
	var tilts: PackedFloat32Array = agents.tilts
	var missing: PackedInt32Array = agents.missing
	var burn_ages: PackedFloat32Array = agents.burn_ages
	var ice_looks: PackedInt32Array = agents.ice_looks
	var soul_looks: PackedInt32Array = agents.soul_looks
	var healths: PackedFloat32Array = agents.healths
	var wounds: PackedInt32Array = agents.wounds
	var max_healths: PackedFloat32Array = agents.max_healths
	var serials: PackedInt32Array = agents.serials
	var casts: PackedFloat32Array = agents.casts
	var fraction: float = Engine.get_physics_interpolation_fraction()

	for i in count:
		var position: Vector3 = previous[i].lerp(positions[i], fraction)
		var type_id: int = type_ids[i]
		var batch: int = _batch_of_type[type_id]
		if batch == -1:
			batch = _find_batch(type_id)
		var buffer: PackedFloat32Array = _buffers[batch]
		var offset: int = _written[batch] * _STRIDE
		_written[batch] += 1
		var body_scale: float = _scales[type_id]
		var yaw: float = yaws[i]
		var cos_yaw: float = cos(yaw) * body_scale
		var sin_yaw: float = sin(yaw) * body_scale
		var tint: Color = _tints[type_id]
		var phase: float = phases[i]
		var flags: int = status_flags[i]
		var burnt: int = 0
		if burn_ages[i] > 0.0:
			burnt = clampi(3 + int(burn_ages[i] / _BURNT_TIME * 12.0), 3, 15) << _BURNT_SHIFT
		# Burning, Bleeding, ice and charge have looks of their own.
		flags &= ~_OWN_LOOKS
		if flags != 0:
			tint = tint.lerp(_get_status_tint(flags), _STATUS_BLEND)
		# Transform, as three rows of a 3x4 matrix. An upright body leans by
		# 0, so its up axis is straight up.
		var tilt: float = tilts[i]
		var rise: float = 1.0
		var lean: float = 0.0
		if tilt != 0.0:
			rise = cos(tilt)
			lean = sin(tilt)
			# Turn around the middle of the body, not the feet, and let a
			# lying body rest on the floor.
			position.y += body_scale * (0.2 + 0.7 * absf(rise) - 0.9 * rise)
			position.x -= sin_yaw * lean * 0.9
			position.z -= cos_yaw * lean * 0.9
			if agents.body_flags[i] & HordeSteering.IN_AIR:
				phase = _time * _KICK_SPEED + i
		var strike: float = casts[i]
		if strike == 0.0 and absf(player.x - position.x) < _STRIKE_RANGE and absf(player.z - position.z) < _STRIKE_RANGE:
			strike = get_strike(i, position, player)
		buffer[offset] = cos_yaw
		buffer[offset + 1] = sin_yaw * lean
		buffer[offset + 2] = sin_yaw * rise
		buffer[offset + 3] = position.x
		buffer[offset + 5] = body_scale * rise
		buffer[offset + 6] = -body_scale * lean
		buffer[offset + 7] = position.y
		buffer[offset + 8] = -sin_yaw
		buffer[offset + 9] = cos_yaw * lean
		buffer[offset + 10] = cos_yaw * rise
		buffer[offset + 11] = position.z
		buffer[offset + 12] = tint.r
		buffer[offset + 13] = tint.g
		buffer[offset + 14] = tint.b
		# Lost health and open wounds both show as blood on the body.
		buffer[offset + 15] = maxf(1.0 - healths[i] / maxf(max_healths[i], 1.0), wounds[i] * 0.085)
		# Custom data: walk phase, blow and number, hit flash, missing limbs.
		buffer[offset + 16] = phase
		buffer[offset + 17] = 1.0 + 2.0 * floorf(strike * 63.0) + 128.0 * (serials[i] % 31 + 1)
		buffer[offset + 18] = clampf(flashes[i] / MannequinSpec.FLASH_TIME, 0.0, 1.0) + 2.0 * flash_schools[i]
		buffer[offset + 19] = float(missing[i] | burnt | ice_looks[i] | soul_looks[i])

	for batch in _batches.size():
		if _written[batch] > 0:
			_batches[batch].buffer = _buffers[batch]
		_batches[batch].visible_instance_count = _written[batch]


## How far a blow is, from 0 to 1. Up to 0.5 the arm goes up, then it comes
## down. It is up when the enemy gets within reach, which is when it hurts.
func get_strike(index: int, position: Vector3, player: Vector3) -> float:
	var agents: HordeAgents = _sim.get("agents")
	var cooldown: float = agents.attack_cooldowns[index]
	var since: float = _ATTACK_INTERVAL - cooldown
	if cooldown > 0.0 and since < _BLOW_TIME:
		return 0.5 + 0.5 * maxf(since, 0.0) / _BLOW_TIME
	if agents.attack_scales[index] <= 0.0 or agents.slows[index] <= 0.0 or absf(player.y - position.y) > _STRIKE_RANGE:
		return 0.0
	var gap: float = Vector2(player.x - position.x, player.z - position.z).length() - agents.radii[index] - _REACH
	var near: float = clampf(1.0 - gap / _RAISE_FROM, 0.0, 1.0)
	return 0.5 * minf(near, clampf(1.0 - cooldown / _RAISE_TIME, 0.0, 1.0))


func _get_player_position() -> Vector3:
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return Vector3.INF
	return player.get_global_transform_interpolated().origin


func _prepare() -> void:
	if _sim is HordeSim:
		for type_id in FloorCast.current().get_type_ids():
			_find_batch(type_id)
		return
	for type_id in _types.size():
		_find_batch(type_id)


## The batch that draws this type. Makes it if there is none yet.
func _find_batch(type_id: int) -> int:
	var kind: BodyKind = BodyKind.of(_types[type_id])
	if kind not in _kinds:
		var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
		instance.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(instance)
		_add_batch(instance, kind)
	_batch_of_type[type_id] = _kinds.find(kind)
	return _batch_of_type[type_id]


func _add_batch(instance: MultiMeshInstance3D, kind: BodyKind) -> void:
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = MannequinMesh.build(MannequinSpec.ALL_PARTS, Vector3.ZERO, kind, true)
	var capacity: int = _sim.get("max_agents")
	batch.instance_count = capacity
	batch.visible_instance_count = 0
	# A fixed, generous box saves the engine from measuring the horde.
	batch.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))
	instance.multimesh = batch
	instance.material_override = kind.make_material()
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(capacity * _STRIDE)
	_kinds.append(kind)
	_batches.append(batch)
	_buffers.append(buffer)
	_written.append(0)


## The colour of the first status in Status.SHOW_ORDER that `flags` holds.
func _get_status_tint(flags: int) -> Color:
	for kind in Status.SHOW_ORDER:
		if flags & (1 << kind):
			return _status_tints[kind]
	return Color.WHITE
