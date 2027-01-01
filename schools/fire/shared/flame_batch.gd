class_name FlameBatch
extends MultiMeshInstance3D
## Flames that stand where they erupted, for the whole level in one batch. A
## flame is added once. Its shader lets it shoot up and burn out by itself.
## Visual only.
##
##   FlameBatch.of(self).add(foot, 0.7, 1.8, lean, 0.6)
##
## The Flame Wave lays rows of them, and a Fire Ring that falls outward does.

const _GROUP: String = "fire_flames"
const _SHADER: Shader = preload("res://schools/fire/shared/flame_batch.gdshader")
## With more than this many, new ones are left out.
const _MOST: int = 420
## From this many on they burn lower, down to the share they have at _MOST.
const _CROWDED_FROM: int = 70
const _LOWEST: float = 0.5
## Numbers that a MultiMesh keeps for each: its transform and its custom data.
const _STRIDE: int = 16

## What the MultiMesh gets for each flame, and when each has burnt out.
var _flames: Array[PackedFloat32Array] = []
var _ends: PackedFloat32Array = PackedFloat32Array()
var _now: float = 0.0
var _crowding: float = 1.0


## The one batch that all fires of the level share.
static func of(source: Node) -> FlameBatch:
	var batch: FlameBatch = source.get_tree().get_first_node_in_group(_GROUP) as FlameBatch
	if batch == null:
		batch = FlameBatch.new()
		Level.of(source).add_child(batch)
	return batch


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0
	material_override = FlameMeshes.make_paint(_SHADER)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = FlameMeshes.single()
	multimesh.instance_count = _MOST
	multimesh.visible_instance_count = 0


func _process(delta: float) -> void:
	_now += delta
	(material_override as ShaderMaterial).set_shader_parameter("now", _now)
	for n in range(_flames.size() - 1, -1, -1):
		if _ends[n] < _now:
			_flames.remove_at(n)
			_ends.remove_at(n)
	multimesh.visible_instance_count = _flames.size()
	var crowded: float = clampf(float(_flames.size() - _CROWDED_FROM) / (_MOST - _CROWDED_FROM), 0.0, 1.0)
	_crowding = move_toward(_crowding, lerpf(1.0, _LOWEST, sqrt(crowded)), delta * 2.0)
	(material_override as ShaderMaterial).set_shader_parameter("crowding", _crowding)
	if not _flames.is_empty():
		_show_far_to_near()


## Flames are see-through, so a near one has to be painted over a far one.
func _show_far_to_near() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var eye: Vector3 = camera.global_position if camera != null else Vector3.ZERO
	# One number holds both the distance and which flame it is. Sorting plain
	# numbers is much faster than sorting with a function.
	var order: PackedInt64Array = PackedInt64Array()
	for n in _flames.size():
		var flame: PackedFloat32Array = _flames[n]
		var away: float = eye.distance_to(Vector3(flame[3], flame[7], flame[11]))
		order.append(int(away * 100.0) * _MOST + n)
	order.sort()
	var buffer: PackedFloat32Array = PackedFloat32Array()
	for n in range(order.size() - 1, -1, -1):
		buffer.append_array(_flames[order[n] % _MOST])
	buffer.resize(_MOST * _STRIDE)
	multimesh.buffer = buffer


## `wide` is half its width and `tall` its height, in meters. `lean` is flat:
## how far its tip goes aside for each meter of height. `delay` in seconds.
## `haste` above 1 makes the fire stream up faster, for a jet.
func add(foot: Vector3, wide: float, tall: float, lean: Vector3, seconds: float, delay: float = 0.0, haste: float = 1.0) -> void:
	if _flames.size() >= _MOST:
		return
	var life: float = seconds * randf_range(0.8, 1.2)
	_flames.append(PackedFloat32Array([
		wide, lean.x, 0.0, foot.x,
		tall, lean.z, 0.0, foot.y,
		0.0, 0.0, 0.0, foot.z,
		_now + delay, randf(), life, haste]))
	_ends.append(_now + delay + life)
