class_name FirePatchesView
extends Node3D
## Draws the patches of FirePatches: the glowing floor in one batch and the
## flames that stand on it in another. Visual only.

const _FLOOR_SHADER: Shader = preload("res://shaders/fire_floor.gdshader")
const _STRIDE: int = 16
const _MAX_FLAMES: int = 520
const _MOST_PER_PATCH: int = 26
const _GOLDEN_ANGLE: float = 2.39996
const _LIGHT_TIME: float = 0.18
const _FADE_TIME: float = 0.6
## The floor of a patch is drawn a little wider than it burns.
const _FLOOR_SCALE: float = 1.2

var patches: FirePatches

var _floor: MultiMeshInstance3D
var _flames: FlameCards
var _buffer: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_floor = make_floor(FirePatches.CAPACITY)
	add_child(_floor)
	_buffer.resize(FirePatches.CAPACITY * _STRIDE)
	_flames = FlameCards.make(_MAX_FLAMES)
	add_child(_flames)


## A batch of flat squares in the burning floor shader.
static func make_floor(capacity: int) -> MultiMeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _FLOOR_SHADER
	# Under everything else that is see-through, or it hides the flames.
	material.render_priority = -1
	plane.material = material
	var batch: MultiMeshInstance3D = MultiMeshInstance3D.new()
	batch.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.multimesh.use_custom_data = true
	batch.multimesh.mesh = plane
	batch.multimesh.instance_count = capacity
	batch.multimesh.visible_instance_count = 0
	batch.multimesh.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))
	return batch


## Writes one square into the buffer of a batch from make_floor().
static func write_floor(buffer: PackedFloat32Array, slot: int, place: Vector3, radius: float, look_seed: float, glow: float, scorch: float, molten: float) -> void:
	var at: int = slot * _STRIDE
	buffer[at] = radius
	buffer[at + 3] = place.x
	buffer[at + 5] = 1.0
	# Each square lies a hair above the last, so overlaps do not flicker.
	buffer[at + 7] = place.y + 0.03 + fmod(slot * 0.0007, 0.05)
	buffer[at + 10] = radius
	buffer[at + 11] = place.z
	buffer[at + 12] = look_seed
	buffer[at + 13] = glow
	buffer[at + 14] = scorch
	buffer[at + 15] = molten


func _process(_delta: float) -> void:
	_flames.clear()
	var shown: int = 0
	for patch in patches.all:
		var fade: float = clampf(patch.age / _LIGHT_TIME, 0.0, 1.0) * clampf(patch.time_left / _FADE_TIME, 0.0, 1.0)
		var molten: float = 1.0 if patch.look == FirePatch.Look.MOLTEN else 0.0
		write_floor(_buffer, shown, patch.position, patch.radius * _FLOOR_SCALE, patch.flame_seed, fade * (0.9 + molten * 0.5 + patch.flare * 0.7), minf(fade * 2.0, 1.0), molten)
		shown += 1
		_add_flames(patch, fade)
		FireLights.offer(self, patch.position, clampf(patch.radius * 0.6, 0.3, 3.0) * fade)
	if shown > 0:
		_floor.multimesh.buffer = _buffer
	_floor.multimesh.visible_instance_count = shown
	_flames.show_cards()


func _add_flames(patch: FirePatch, fade: float) -> void:
	if patch.flame_height <= 0.0:
		return
	var total: int = clampi(roundi(patch.radius * patch.radius * 2.6), 3, _MOST_PER_PATCH)
	var tall: float = (1.0 + minf(patch.radius, 4.0) * 0.17) * patch.flame_height * (1.0 + patch.flare * 1.2)
	if patch.look == FirePatch.Look.MOLTEN:
		tall *= 0.55
	for n in total:
		var angle: float = n * _GOLDEN_ANGLE + patch.flame_seed * TAU
		var out: float = sqrt((n + 0.4) / total) * patch.radius * 0.86
		var place: Vector3 = patch.position + Vector3(cos(angle) * out, 0.0, sin(angle) * out)
		var own: float = fmod(patch.flame_seed + n * 0.379, 1.0)
		var size: float = tall * (0.7 + own * 0.6) * (1.15 - 0.4 * out / patch.radius)
		_flames.add(place, size * lerpf(0.7, 1.15, fmod(own * 7.3, 1.0)), size * lerpf(0.4, 1.0, fade), own, fade * 0.92, 0.0, 0.35)
