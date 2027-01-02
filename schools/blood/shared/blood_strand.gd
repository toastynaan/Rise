class_name BloodStrand
extends MeshInstance3D
## A rope of running blood through a row of points: the whip, the chains, the tail
## of a spear. Visual only.
##
##   var strand: BloodStrand = BloodStrand.make(0.12)
##   add_child(strand)
##   strand.show_path(points)             as often as it moves. In world space
##   strand.show_path(points, widths)     with the share of its width at each point
##   strand.let_go()                      it tears into drops and is gone
##
## make(0.1, 3) gives three thin strings that wind around each other, make(0.1, 2)
## two that cross like the links of a chain.

const _SHADER: Shader = preload("res://schools/blood/shared/strand.gdshader")
const _GO_TIME: float = 0.28
const _ROUND_STEPS: int = 4

var half_width: float = 0.1

## Its points lie far apart, so it is rounded off between them.
var is_smooth: bool = false

var _sheet: ImmediateMesh = ImmediateMesh.new()
var _rounded: PackedVector3Array = PackedVector3Array()
var _rounded_widths: PackedFloat32Array = PackedFloat32Array()

static var _materials: Dictionary = {}


static func make(wide: float, strings: int = 0, pace: float = 3.0) -> BloodStrand:
	var strand: BloodStrand = BloodStrand.new()
	strand.half_width = wide
	strand.material_override = get_look(strings, pace)
	return strand


static func get_look(strings: int, pace: float) -> ShaderMaterial:
	var key: Vector2 = Vector2(strings, pace)
	if not _materials.has(key):
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _SHADER
		material.set_shader_parameter("braid", float(strings))
		material.set_shader_parameter("pace", pace)
		_materials[key] = material
	return _materials[key]


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _sheet


## `widths` is the share of its width at each point. Without it the rope gets thin
## toward its last point. `start` is how many meters along it the first point is. A
## tail that is pulled along counts down from there, so that its knots stay where
## they are in the world.
func show_path(points: PackedVector3Array, widths: PackedFloat32Array = PackedFloat32Array(), start: float = 0.0) -> void:
	_sheet.clear_surfaces()
	if points.size() < 2:
		return
	if is_smooth and points.size() > 2:
		_round_off(points, widths)
		points = _rounded
		widths = _rounded_widths
	_sheet.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var along: float = 0.0
	for n in points.size():
		if n > 0:
			along += points[n].distance_to(points[n - 1])
		var way: Vector3 = points[mini(n + 1, points.size() - 1)] - points[maxi(n - 1, 0)]
		way = way.normalized() if way.length_squared() > 0.000001 else Vector3.FORWARD
		var share: float = widths[n] if n < widths.size() else 1.0 - 0.85 * float(n) / (points.size() - 1)
		for side: float in [-1.0, 1.0]:
			_sheet.surface_set_normal(way)
			_sheet.surface_set_uv(Vector2(absf(start - along), side))
			_sheet.surface_set_uv2(Vector2(half_width * share, 0.0))
			_sheet.surface_add_vertex(points[n])
	_sheet.surface_end()


func _round_off(points: PackedVector3Array, widths: PackedFloat32Array) -> void:
	_rounded.clear()
	_rounded_widths.clear()
	var last: int = points.size() - 1
	for n in last:
		for step in _ROUND_STEPS:
			var share: float = float(step) / _ROUND_STEPS
			_rounded.append(points[n].cubic_interpolate(points[n + 1], points[maxi(n - 1, 0)], points[mini(n + 2, last)], share))
			_rounded_widths.append(lerpf(widths[n], widths[n + 1], share) if widths.size() > last else 1.0 - 0.85 * (n + share) / last)
	_rounded.append(points[last])
	_rounded_widths.append(widths[last] if widths.size() > last else 0.15)


func set_torn(share: float) -> void:
	set_instance_shader_parameter("torn", share)


## It stays where it is, tears and is gone.
func let_go(seconds: float = _GO_TIME) -> void:
	if get_parent() != Level.of(self):
		reparent(Level.of(self))
	var tween: Tween = create_tween()
	tween.tween_method(set_torn, 0.0, 1.0, seconds)
	tween.tween_callback(queue_free)
