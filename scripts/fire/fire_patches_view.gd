class_name FirePatchesView
extends Node3D
## Draws the patches of FirePatches: low flames that stand on them, in one batch
## for each size, and the ground that they burn. RoundFires draws the flames of
## the round ones. Visual only.

const _SHADER: Shader = preload("res://schools/fire/shared/field_fire.gdshader")
## How many flames a patch has, and up to which radius in meters.
const _FLAMES: Array[int] = [7, 17, 32]
const _UP_TO: Array[float] = [1.4, 2.8, INF]
const _GROWS_IN: float = 0.2
const _DIES_IN: float = 0.7
## Molten ground glows more, and burns lower.
const _MOLTEN_HEIGHT: float = 0.55
## A patch that has moved this far, in its own radius, burns new ground.
const _NEW_GROUND: float = 0.55
const _STAYS_HOT: float = 0.3

var patches: FirePatches

var _batches: Array[MultiMeshInstance3D] = []
## The ground under each patch: FirePatch to BurntGround.Mark.
var _burnt: Dictionary = {}
var _now: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for count in _FLAMES:
		var batch: MultiMeshInstance3D = make_batch(FlameMeshes.field(count, 0), _SHADER)
		add_child(batch)
		_batches.append(batch)


## A batch with room for every patch.
static func make_batch(shape: Mesh, shader: Shader) -> MultiMeshInstance3D:
	var batch: MultiMeshInstance3D = MultiMeshInstance3D.new()
	batch.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.extra_cull_margin = 16384.0
	batch.material_override = FlameMeshes.make_paint(shader)
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.multimesh.use_custom_data = true
	batch.multimesh.mesh = shape
	batch.multimesh.instance_count = FirePatches.CAPACITY
	batch.multimesh.visible_instance_count = 0
	return batch


## Patches of one kind, the furthest first. They are see-through, so a near one
## has to be painted over a far one.
static func sort_far_to_near(all: Array[FirePatch], camera: Camera3D) -> void:
	if camera == null or all.size() < 2:
		return
	var eye: Vector3 = camera.global_position
	all.sort_custom(func(a: FirePatch, b: FirePatch) -> bool: return a.position.distance_squared_to(eye) > b.position.distance_squared_to(eye))


func _process(delta: float) -> void:
	_now += delta
	_burn_ground()
	var camera: Camera3D = get_viewport().get_camera_3d()
	var shown: Array[FirePatch] = patches.all.filter(func(patch: FirePatch) -> bool: return patch.look != FirePatch.Look.ROUND and patch.flame_height > 0.0)
	sort_far_to_near(shown, camera)
	var sector: int = FlameMeshes.get_sector(camera)
	var counts: Array[int] = [0, 0, 0]
	for patch in shown:
		var kind: int = 0
		while patch.radius > _UP_TO[kind]:
			kind += 1
		_show_flames(patch, _batches[kind].multimesh, counts[kind])
		counts[kind] += 1
	for kind in _batches.size():
		_batches[kind].multimesh.visible_instance_count = counts[kind]
		_batches[kind].multimesh.mesh = FlameMeshes.field(_FLAMES[kind], sector)
		(_batches[kind].material_override as ShaderMaterial).set_shader_parameter("now", _now)


func _show_flames(patch: FirePatch, batch: MultiMesh, slot: int) -> void:
	var lit: float = clampf(patch.age / _GROWS_IN, 0.0, 1.0)
	var burnt: float = 1.0 - clampf(patch.time_left / _DIES_IN, 0.0, 1.0)
	var tall: float = patch.flame_height * (1.0 + patch.flare * 0.8)
	if patch.look == FirePatch.Look.MOLTEN:
		tall *= _MOLTEN_HEIGHT
	batch.set_instance_transform(slot, Transform3D(GroundTilt.get_basis(self, patch.position).scaled(Vector3.ONE * patch.radius), patch.position))
	batch.set_instance_custom_data(slot, Color(patch.flame_seed, lit, burnt, tall))
	FireLights.offer(self, patch.position, clampf(patch.radius * 0.6, 0.3, 3.0) * lit * (1.0 - burnt))


## The ground stays hot for as long as a fire stands on it. A fire that goes
## along with the player burns none.
func _burn_ground() -> void:
	for patch: FirePatch in _burnt.keys():
		if not patch.is_burning():
			_burnt.erase(patch)
	for patch in patches.all:
		if patch.is_carried or not patch.is_burning():
			continue
		var mark: BurntGround.Mark = _burnt.get(patch)
		if mark == null or mark.place.distance_to(patch.position) > patch.radius * _NEW_GROUND:
			mark = BurntGround.burn(self, patch.position, patch.radius, _STAYS_HOT, float(patch.look == FirePatch.Look.MOLTEN))
			if mark != null:
				_burnt[patch] = mark
		elif mark.hot_until < BurntGround.of(self).get_time() + _STAYS_HOT * 0.5:
			BurntGround.of(self).keep_hot(mark, _STAYS_HOT)
