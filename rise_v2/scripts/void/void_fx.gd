class_name VoidFx
extends Node3D
## The short effects of the Void school, all pooled.
##
##   VoidFx.blink(self, from, to)       somebody vanished here, appeared there
##   VoidFx.implode(self, place, 3.0)   a ring that runs inward, and a light
##   VoidFx.ring(self, place, 3.0)      a ring that runs outward
##   VoidFx.thread(self, from, to)      a dark line between two places
##
## Visual only.

const _GROUP: String = "void_fx"
const _RINGS: int = 16
const _RING_TIME: float = 0.32
const _LIGHTS: int = 3
const _LIGHTS_PER_SECOND: float = 3.0
const _MARKS: int = 160
const _MARK_TIME: float = 0.3
const _MARK_SIZE: Vector2 = Vector2(0.55, 1.15)
const _THREADS: int = 48
const _THREAD_TIME: float = 0.22
const _RING_SHADER: Shader = preload("res://shaders/force_ring.gdshader")
const _MARK_SHADER: Shader = preload("res://shaders/void_mark.gdshader")

var _rings: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _tweens: Dictionary = {}
var _next_ring: int = 0
var _next_light: int = 0
var _light_wait: float = 0.0
var _marks: MultiMesh
var _mark_places: PackedVector3Array = PackedVector3Array()
var _mark_ages: PackedFloat32Array = PackedFloat32Array()
var _threads: MultiMesh
var _thread_shapes: Array[Transform3D] = []
var _thread_ages: PackedFloat32Array = PackedFloat32Array()


static func blink(source: Node, from: Vector3, to: Vector3) -> void:
	var fx: VoidFx = _find(source)
	fx._mark(from)
	fx._mark(to)


## One slit of light: somebody appeared or vanished here.
static func mark(source: Node, place: Vector3) -> void:
	_find(source)._mark(place)


static func implode(source: Node, at: Vector3, radius: float, has_light: bool = true) -> void:
	var fx: VoidFx = _find(source)
	fx._show_ring(at, radius, true)
	if has_light:
		fx._show_light(at, radius + 3.0)


static func ring(source: Node, at: Vector3, radius: float) -> void:
	_find(source)._show_ring(at, radius, false)


static func thread(source: Node, from: Vector3, to: Vector3, width: float = 0.05) -> void:
	var fx: VoidFx = _find(source)
	if fx._thread_ages.size() < _THREADS and from.distance_to(to) > 0.1:
		fx._thread_shapes.append(ForceLook.stretch(from, to, width))
		fx._thread_ages.append(0.0)


static func _find(source: Node) -> VoidFx:
	var fx: VoidFx = source.get_tree().get_first_node_in_group(_GROUP) as VoidFx
	if fx == null:
		fx = VoidFx.new()
		Level.of(source).add_child(fx)
	return fx


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	for n in _RINGS:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _RING_SHADER
		material.set_shader_parameter("tint", VoidLook.TINT)
		material.set_shader_parameter("core_color", Vector3(1.0, 0.85, 1.0))
		var visual: MeshInstance3D = ForceLook.make_visual(plane, material)
		visual.visible = false
		add_child(visual)
		_rings.append(visual)
	for n in _LIGHTS:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(0.72, 0.4, 1.0)
		light.light_specular = 0.2
		light.visible = false
		add_child(light)
		_lights.append(light)
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(2.0, 2.0)
	var mark_material: ShaderMaterial = ShaderMaterial.new()
	mark_material.shader = _MARK_SHADER
	_marks = PooledBatch.add_to(self, sheet, mark_material, _MARKS, false)
	var line: CylinderMesh = CylinderMesh.new()
	line.top_radius = 1.0
	line.bottom_radius = 1.0
	line.height = 1.0
	line.radial_segments = 5
	line.rings = 1
	var line_material: StandardMaterial3D = StandardMaterial3D.new()
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_material.vertex_color_use_as_albedo = true
	_threads = PooledBatch.add_to(self, line, line_material, _THREADS, false)


func _process(delta: float) -> void:
	_light_wait -= delta
	for n in range(_mark_ages.size() - 1, -1, -1):
		_mark_ages[n] += delta / _MARK_TIME
		if _mark_ages[n] >= 1.0:
			_mark_ages.remove_at(n)
			_mark_places.remove_at(n)
	_marks.visible_instance_count = _mark_ages.size()
	var shape: Basis = Basis.from_scale(Vector3(_MARK_SIZE.x, _MARK_SIZE.y, 1.0))
	for n in _mark_ages.size():
		_marks.set_instance_transform(n, Transform3D(shape, _mark_places[n]))
		_marks.set_instance_custom_data(n, Color(_mark_ages[n], 0.0, 0.0, 0.0))
	for n in range(_thread_ages.size() - 1, -1, -1):
		_thread_ages[n] += delta / _THREAD_TIME
		if _thread_ages[n] >= 1.0:
			_thread_ages.remove_at(n)
			_thread_shapes.remove_at(n)
	_threads.visible_instance_count = _thread_ages.size()
	for n in _thread_ages.size():
		_threads.set_instance_transform(n, _thread_shapes[n])
		_threads.set_instance_color(n, Color(0.55, 0.25, 0.85, (1.0 - _thread_ages[n]) * 0.7))


func _mark(place: Vector3) -> void:
	if _mark_ages.size() < _MARKS:
		_mark_places.append(place + Vector3.UP * _MARK_SIZE.y)
		_mark_ages.append(0.0)


func _show_ring(at: Vector3, radius: float, is_inward: bool) -> void:
	var visual: MeshInstance3D = _rings[_next_ring]
	_next_ring = (_next_ring + 1) % _RINGS
	visual.global_position = at + Vector3.UP * 0.14
	visual.scale = Vector3(radius, 1.0, radius) * 1.06
	visual.rotation.y = randf() * TAU
	var material: ShaderMaterial = visual.material_override
	var from: float = 0.72 if is_inward else 0.0
	material.set_shader_parameter("progress", from)
	material.set_shader_parameter("strength", 0.9 if is_inward else 0.6)
	var tween: Tween = _restart(visual)
	tween.tween_property(material, "shader_parameter/progress", 0.0 if is_inward else 1.0, _RING_TIME).from(from).set_ease(Tween.EASE_IN if is_inward else Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(visual.hide)


func _show_light(at: Vector3, reach: float) -> void:
	if _light_wait > 0.0:
		return
	_light_wait = 1.0 / _LIGHTS_PER_SECOND
	var light: OmniLight3D = _lights[_next_light]
	_next_light = (_next_light + 1) % _LIGHTS
	light.global_position = at + Vector3.UP * 1.8
	light.omni_range = reach
	light.light_energy = 0.0
	var tween: Tween = _restart(light)
	tween.tween_property(light, "light_energy", 2.0, 0.06)
	tween.tween_property(light, "light_energy", 0.0, 0.3)
	tween.tween_callback(light.hide)


## Shows a node and stops what it was still doing.
func _restart(visual: Node3D) -> Tween:
	var old: Tween = _tweens.get(visual)
	if old != null:
		old.kill()
	visual.show()
	var tween: Tween = create_tween()
	_tweens[visual] = tween
	return tween
