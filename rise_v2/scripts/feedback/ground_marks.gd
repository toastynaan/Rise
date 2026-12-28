class_name GroundMarks
extends Node3D
## What a heavy blow leaves in the ground for a few seconds: cracks that glow
## in the paint of the school and go dark, or the long scar of a blade.
##
##   GroundMarks.crack(self, place, 3.0, Schools.School.FORCE)
##   GroundMarks.scar(self, from, to, 0.3, Schools.School.BLADE)
##
## One draw call shows them all. The oldest makes room for a new one. Visual
## only.

const _GROUP: StringName = &"ground_marks"
const _SHADER: Shader = preload("res://shaders/ground_mark.gdshader")
const _CAPACITY: int = 40
const _SECONDS: float = 4.0
const _MOST_PER_TICK: int = 3
## Smaller blows leave nothing.
const _LEAST_RADIUS: float = 1.2
## Two cracks closer than this share of a radius are one.
const _APART: float = 0.5
## A blow higher above the ground than this does not mark it, in meters.
const _HIGHEST: float = 1.6

var _batch: MultiMesh
var _material: ShaderMaterial = ShaderMaterial.new()
var _clock: float = 1.0
var _next: int = 0
var _last_tick: int = -1
var _shown: int = 0
var _last_place: Vector3 = Vector3.INF
var _last_time: float = -1.0


static func crack(source: Node, place: Vector3, radius: float, school: int) -> void:
	if radius >= _LEAST_RADIUS:
		_find(source)._add_crack(place, radius, school)


static func scar(source: Node, from: Vector3, to: Vector3, half_width: float, school: int) -> void:
	_find(source)._add_scar(from, to, half_width, school)


static func _find(source: Node) -> GroundMarks:
	var marks: GroundMarks = source.get_tree().get_first_node_in_group(_GROUP) as GroundMarks
	if marks == null:
		marks = GroundMarks.new()
		Level.of(source).add_child(marks)
	return marks


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material.shader = _SHADER
	_material.render_priority = -1
	_material.set_shader_parameter("inks", SchoolPaint.to_linear(SchoolPaint.INK))
	_material.set_shader_parameter("mids", SchoolPaint.to_linear(SchoolPaint.MID))
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	_batch = PooledBatch.add_to(self, plane, _material, _CAPACITY, false)
	_batch.visible_instance_count = 0


func _process(delta: float) -> void:
	_clock += delta
	_material.set_shader_parameter("now", _clock)


func _add_crack(place: Vector3, radius: float, school: int) -> void:
	# A move that strikes the same place again and again leaves one mark.
	if _clock - _last_time < 0.4 and place.distance_to(_last_place) < radius * _APART:
		return
	_last_place = place
	_last_time = _clock
	_put(place, Basis(Vector3.UP, randf() * TAU).scaled_local(Vector3(radius, 1.0, radius)), school, 0.0, radius)


func _add_scar(from: Vector3, to: Vector3, half_width: float, school: int) -> void:
	var way: Vector3 = to - from
	way.y = 0.0
	if way.length() < 0.5:
		return
	var size: Vector3 = Vector3(half_width, 1.0, way.length() * 0.5)
	_put((from + to) * 0.5, Basis.looking_at(way.normalized(), Vector3.UP).scaled_local(size), school, 1.0, way.length() * 0.5)


func _put(place: Vector3, shape: Basis, school: int, is_scar: float, radius: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		var height: float = horde.nav.height_at(place)
		if place.y > height + _HIGHEST:
			return
		place.y = height
	var tick: int = Engine.get_physics_frames()
	if tick != _last_tick:
		_last_tick = tick
		_shown = 0
	if _shown >= _MOST_PER_TICK:
		return
	_shown += 1
	var lean: Basis = GroundTilt.get_basis(self, place)
	_batch.set_instance_transform(_next, Transform3D(lean * shape, place + lean.y * 0.05))
	_batch.set_instance_color(_next, Color(school, is_scar, 0.0, 1.0))
	_batch.set_instance_custom_data(_next, Color(_clock, _SECONDS * randf_range(0.85, 1.15), randf() * 40.0, radius))
	_batch.visible_instance_count = maxi(_batch.visible_instance_count, _next + 1)
	_next = (_next + 1) % _CAPACITY
