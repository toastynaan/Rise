class_name MineLook
extends Node3D
## How a Fire Mine looks: a lump of coal with glowing cracks that beat like a
## heart, and a thin ring on the ground that shows how near is too near. Visual
## only.

const _LUMP_SHADER: Shader = preload("res://schools/fire/fire_mine/look/mine_lump.gdshader")
const _RING_SHADER: Shader = preload("res://schools/fire/fire_mine/look/mine_ring.gdshader")
const _LUMP_RADIUS: float = 0.3
const _GROWS_IN: float = 0.3
const _SMOKE_GAP: float = 0.5

## 0 to 1: how close it is to going off, or how ripe it is.
var heat: float = 0.0

static var _lump_paint: ShaderMaterial
static var _ring_paint: ShaderMaterial
static var _ball: SphereMesh
static var _plane: PlaneMesh

var _lump: MeshInstance3D
var _ring: MeshInstance3D
var _age: float = 0.0
var _size: float = 1.0
var _trigger: float = 1.0
var _smoke_wait: float = randf() * _SMOKE_GAP


func start(size: float, trigger: float) -> void:
	_size = size
	_trigger = trigger


func _ready() -> void:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radial_segments = 14
		_ball.rings = 7
		_plane = PlaneMesh.new()
		_plane.size = Vector2(2.0, 2.0)
		_lump_paint = FlameMeshes.make_paint(_LUMP_SHADER)
		_ring_paint = FlameMeshes.make_paint(_RING_SHADER)
		_ring_paint.render_priority = -1
	_lump = _add_part(_ball, _lump_paint)
	_ring = _add_part(_plane, _ring_paint)
	_ring.top_level = true


func _add_part(shape: Mesh, paint: ShaderMaterial) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = shape
	part.material_override = paint
	part.set_instance_shader_parameter("own", randf())
	add_child(part)
	return part


func _process(delta: float) -> void:
	_age += delta
	var up: float = clampf(_age / _GROWS_IN, 0.0, 1.0)
	# It swells just before it bursts.
	_lump.scale = Vector3(1.0, 0.78, 1.0) * _LUMP_RADIUS * 2.0 * _size * (0.4 + 0.6 * up) * (1.0 + 0.35 * heat)
	_lump.position.y = _LUMP_RADIUS * 0.5 * _size
	_lump.set_instance_shader_parameter("heat", heat)
	_ring.global_transform = (get_parent() as Node3D).global_transform.translated_local(Vector3.UP * 0.07).scaled_local(Vector3.ONE * _trigger * up)
	_ring.set_instance_shader_parameter("heat", heat)
	FireLights.offer(self, global_position + Vector3.UP * 0.4, 0.1 + heat * 0.5)
	_smoke_wait -= delta
	if _smoke_wait <= 0.0:
		_smoke_wait = _SMOKE_GAP * lerpf(1.0, 0.3, heat)
		FireShed.of(self).flecks.add(_lump.global_position + Vector3.UP * 0.2, Vector3(randf() - 0.5, 2.2, randf() - 0.5), randf_range(0.03, 0.06))
