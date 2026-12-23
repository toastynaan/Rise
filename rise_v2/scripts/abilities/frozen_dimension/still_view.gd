class_name StillView
extends CanvasLayer
## What Step Outside looks like: the whole view turns cold, and ice grows at
## the feet of everybody the player has walked past. Lies under the HUD.
## A child of WorldStop, so it goes with it.

const _MOST: int = 64
const _FADE_TIME: float = 0.14
const _GROW_TIME: float = 0.18
const _SHADER: Shader = preload("res://shaders/still_world.gdshader")

var stop: WorldStop

var _material: ShaderMaterial
var _age: float = 0.0
var _batch: MultiMesh
var _places: Array[Vector3] = []
var _sizes: PackedFloat32Array = PackedFloat32Array()
var _ages: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	layer = -1
	_material = ShaderMaterial.new()
	_material.shader = _SHADER
	var sheet: ColorRect = ColorRect.new()
	sheet.material = _material
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sheet)
	var root: Node3D = Node3D.new()
	add_child(root)
	_batch = PooledBatch.add_to(root, FrostLook.get_cluster(), FrostLook.ice(), _MOST, false)


## Ice grows on an enemy that stands here.
func add_ice(place: Vector3, size: float) -> void:
	if _places.size() < _MOST:
		_places.append(place)
		_sizes.append(size)
		_ages.append(0.0)


func _process(delta: float) -> void:
	_age += delta
	var strength: float = minf(_age / _FADE_TIME, 1.0)
	if stop != null:
		strength *= clampf(stop.time_left / _FADE_TIME, 0.0, 1.0)
	_material.set_shader_parameter("strength", strength)
	for n in _places.size():
		_ages[n] = minf(_ages[n] + delta / _GROW_TIME, 1.0)
		var size: float = _sizes[n] * _ages[n]
		_batch.set_instance_transform(n, Transform3D(Basis(Vector3.UP, n * 2.4).scaled(Vector3.ONE * maxf(size, 0.01)), _places[n]))
		_batch.set_instance_color(n, FrostLook.TINT)
		_batch.set_instance_custom_data(n, Color(n * 0.13, 0.5, 0.0, 0.0))
	_batch.visible_instance_count = _places.size()
