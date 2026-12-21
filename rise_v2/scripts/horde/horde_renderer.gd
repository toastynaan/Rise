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

const MANNEQUIN_SHADER: Shader = preload("res://shaders/mannequin.gdshader")
## Floats per enemy: 12 for the transform, 4 colour, 4 custom.
const _STRIDE: int = 20

## The HordeSim or ArmySim that owns the bodies drawn here.
var _sim: Node
var _buffer: PackedFloat32Array = PackedFloat32Array()
var _scales: PackedFloat32Array = PackedFloat32Array()
var _tints: Array[Color] = []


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
		# Transform, as three rows of a 3x4 matrix. The zeros never change.
		_buffer[offset] = cos_yaw
		_buffer[offset + 2] = sin_yaw
		_buffer[offset + 3] = position.x
		_buffer[offset + 5] = body_scale
		_buffer[offset + 7] = position.y
		_buffer[offset + 8] = -sin_yaw
		_buffer[offset + 10] = cos_yaw
		_buffer[offset + 11] = position.z
		_buffer[offset + 12] = tint.r
		_buffer[offset + 13] = tint.g
		_buffer[offset + 14] = tint.b
		_buffer[offset + 15] = 1.0
		# Custom data: walk phase, swing amount, hit flash.
		_buffer[offset + 16] = phases[i]
		_buffer[offset + 17] = 1.0
		_buffer[offset + 18] = clampf(flashes[i] / MannequinSpec.FLASH_TIME, 0.0, 1.0)
		offset += _STRIDE

	multimesh.buffer = _buffer
	multimesh.visible_instance_count = count
