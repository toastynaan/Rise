class_name HordeRenderer
extends MultiMeshInstance3D
## Draws every swarm enemy in one batch. The summon army uses a second
## copy of this script to draw itself.
##
## Attach to a MultiMeshInstance3D child of Horde or Army, named
## "Renderer". The parent must have `agents` (HordeAgents), `enemy_types`
## and `max_agents`.
##
## The simulation runs at the physics rate. This script runs every rendered
## frame and places each body between its last two simulated positions, so
## movement stays smooth at any frame rate.
##
## Per enemy it sends a transform, a tint and three animation values. The
## mannequin shader does the rest. See shaders/mannequin.gdshader.
##
## A body that leans (thrown, on its back, crawling) is turned around its
## middle, and a lost limb is hidden. See HordeBodies.
##
## An enemy with a status effect is drawn in that status's colour. A
## Burning one keeps its own colour and turns to coal in the shader. A
## Chilled or Frozen one is covered in ice there. See IceRules. ShockView
## draws the charge on a Shocked one. A Marked one has a pale outline and a
## Fading one is grey, both in the shader. See MarkRules.

const MANNEQUIN_SHADER: Shader = preload("res://shaders/mannequin.gdshader")
## Floats per enemy: 12 for the transform, 4 colour, 4 custom.
const _STRIDE: int = 20
## How far an enemy's colour moves toward its status's colour.
const _STATUS_BLEND: float = 0.6
const _OWN_LOOKS: int = 1 << Status.Kind.BURNING | 1 << Status.Kind.BLEEDING | 1 << Status.Kind.CHILLED | 1 << Status.Kind.FROZEN | 1 << Status.Kind.SHOCKED | 1 << Status.Kind.MARKED | 1 << Status.Kind.BRANDED
## The bits above the missing limbs and open armor say how far a body has
## burned, from 0 to 15. It takes this many seconds to get there.
const _BURNT_SHIFT: int = 11
const _BURNT_TIME: float = 3.5

## The HordeSim or ArmySim that owns the bodies drawn here.
var _sim: Node
var _buffer: PackedFloat32Array = PackedFloat32Array()
var _scales: PackedFloat32Array = PackedFloat32Array()
var _tints: Array[Color] = []
var _status_tints: Array[Color] = []


func _ready() -> void:
	_sim = get_parent()
	# This script blends positions itself. The engine must not do it again.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = MannequinMesh.build(MannequinSpec.ALL_PARTS)
	var capacity: int = _sim.get("max_agents")
	multimesh.instance_count = capacity
	multimesh.visible_instance_count = 0
	# A fixed, generous box saves the engine from measuring the horde.
	multimesh.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))
	_buffer.resize(capacity * _STRIDE)

	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = MANNEQUIN_SHADER
	material_override = material

	var types: Array[EnemyType] = []
	types.assign(_sim.get("enemy_types"))
	for type in types:
		_scales.append(type.body_scale)
		# MultiMesh colours are not converted for display the way material
		# colours are, so convert them here.
		_tints.append(type.tint.srgb_to_linear())
	for color in Status.COLORS:
		_status_tints.append(color.srgb_to_linear())


func _process(_delta: float) -> void:
	var agents: HordeAgents = _sim.get("agents")
	if agents == null:
		return
	var count: int = agents.count
	var positions: PackedVector3Array = agents.positions
	var previous: PackedVector3Array = agents.previous_positions
	var yaws: PackedFloat32Array = agents.yaws
	var type_ids: PackedInt32Array = agents.type_ids
	var phases: PackedFloat32Array = agents.walk_phases
	var flashes: PackedFloat32Array = agents.flash_times
	var status_flags: PackedInt32Array = agents.status_flags
	var tilts: PackedFloat32Array = agents.tilts
	var missing: PackedInt32Array = agents.missing
	var burn_ages: PackedFloat32Array = agents.burn_ages
	var ice_looks: PackedInt32Array = agents.ice_looks
	var soul_looks: PackedInt32Array = agents.soul_looks
	var healths: PackedFloat32Array = agents.healths
	var wounds: PackedInt32Array = agents.wounds
	var max_healths: PackedFloat32Array = agents.max_healths
	var fraction: float = Engine.get_physics_interpolation_fraction()

	var offset: int = 0
	for i in count:
		var position: Vector3 = previous[i].lerp(positions[i], fraction)
		var type_id: int = type_ids[i]
		var body_scale: float = _scales[type_id]
		var yaw: float = yaws[i]
		var cos_yaw: float = cos(yaw) * body_scale
		var sin_yaw: float = sin(yaw) * body_scale
		var tint: Color = _tints[type_id]
		var swing: float = 1.0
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
		_buffer[offset] = cos_yaw
		_buffer[offset + 1] = sin_yaw * lean
		_buffer[offset + 2] = sin_yaw * rise
		_buffer[offset + 3] = position.x
		_buffer[offset + 5] = body_scale * rise
		_buffer[offset + 6] = -body_scale * lean
		_buffer[offset + 7] = position.y
		_buffer[offset + 8] = -sin_yaw
		_buffer[offset + 9] = cos_yaw * lean
		_buffer[offset + 10] = cos_yaw * rise
		_buffer[offset + 11] = position.z
		_buffer[offset + 12] = tint.r
		_buffer[offset + 13] = tint.g
		_buffer[offset + 14] = tint.b
		# Lost health and open wounds both show as blood on the body.
		_buffer[offset + 15] = maxf(1.0 - healths[i] / maxf(max_healths[i], 1.0), wounds[i] * 0.085)
		# Custom data: walk phase, swing amount, hit flash, missing limbs.
		_buffer[offset + 16] = phases[i]
		_buffer[offset + 17] = swing
		_buffer[offset + 18] = clampf(flashes[i] / MannequinSpec.FLASH_TIME, 0.0, 1.0)
		_buffer[offset + 19] = float(missing[i] | burnt | ice_looks[i] | soul_looks[i])
		offset += _STRIDE

	multimesh.buffer = _buffer
	multimesh.visible_instance_count = count


## The colour of the first status in Status.SHOW_ORDER that `flags` holds.
func _get_status_tint(flags: int) -> Color:
	for kind in Status.SHOW_ORDER:
		if flags & (1 << kind):
			return _status_tints[kind]
	return Color.WHITE
