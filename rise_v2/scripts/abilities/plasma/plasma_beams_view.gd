class_name PlasmaBeamsView
extends Node3D
## Draws every beam of PlasmaRule in one batch. The strip turns to the camera
## in the shader. Between two ticks each beam is drawn on its way.

const _WIDTH: float = 0.4
const _STEPS: int = 20
const _GROW: float = 0.15
const _FADE: float = 0.25
const _LIGHTS: int = 4
const _SHADER: Shader = preload("res://shaders/plasma_beam.gdshader")

var _batch: MultiMesh
var _beams: Array[PlasmaBeam] = []
## Where the ends were a tick ago, by beam.
var _before: Dictionary = {}
var _now: Dictionary = {}


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	_batch = PooledBatch.add_to(self, _make_strip(), material, PlasmaRule.MOST, false)


## Called every tick.
func show_beams(beams: Array[PlasmaBeam]) -> void:
	_beams = beams.duplicate()
	_before = _now
	_now = {}
	for beam in _beams:
		_now[beam] = [beam.from, beam.to]
	for n in mini(_LIGHTS, _beams.size()):
		FireLights.offer(self, (_beams[n].from + _beams[n].to) * 0.5, 0.6)


func _process(_delta: float) -> void:
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var count: int = mini(_beams.size(), PlasmaRule.MOST)
	for n in count:
		var beam: PlasmaBeam = _beams[n]
		var ends: Array = _now[beam]
		var old: Array = _before.get(beam, ends)
		var from: Vector3 = (old[0] as Vector3).lerp(ends[0], fraction)
		var way: Vector3 = (old[1] as Vector3).lerp(ends[1], fraction) - from
		if way.length_squared() < 0.0001:
			way = Vector3.UP * 0.01
		var side: Vector3 = way.cross(Vector3.UP).normalized()
		if side == Vector3.ZERO:
			side = Vector3.RIGHT
		_batch.set_instance_transform(n, Transform3D(Basis(side, way, side.cross(way).normalized()), from))
		var strength: float = minf(beam.age / _GROW, 1.0) * clampf(beam.time_left / _FADE, 0.0, 1.0)
		_batch.set_instance_custom_data(n, Color(fmod(absf(beam.get_instance_id() * 0.618), 10.0), strength, _WIDTH, _find_gathering_end(beam)))
	_batch.visible_instance_count = count


## Which end other beams share, so that it does not turn into one white blot:
## 1 at the rod, -1 at the hand, 0 for neither.
func _find_gathering_end(beam: PlasmaBeam) -> float:
	if beam.kind == PlasmaBeam.Kind.SPOKE:
		return 1.0
	if beam.keeps == 0:
		return -1.0
	return 0.0


## A flat strip: x is the side, y goes along from 0 to 1.
func _make_strip() -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array()
	var order: PackedInt32Array = PackedInt32Array()
	for n in _STEPS + 1:
		points.append(Vector3(-1.0, float(n) / _STEPS, 0.0))
		points.append(Vector3(1.0, float(n) / _STEPS, 0.0))
		if n < _STEPS:
			order.append_array([n * 2, n * 2 + 1, n * 2 + 2, n * 2 + 1, n * 2 + 3, n * 2 + 2])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
