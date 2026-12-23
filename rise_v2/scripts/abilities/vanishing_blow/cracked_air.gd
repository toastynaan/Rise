class_name CrackedAir
extends MeshInstance3D
## Air that has cracked like glass: lines run out from where a fist struck it,
## upright in front of the player and along the floor of the cone. They fade
## in time. Visual only.
##
##   CrackedAir.open(self, place, way, 10.0, 0.8, 2.0)

const _AHEAD: float = 2.4
const _HEIGHT: float = 1.25
const _SPOKES: int = 11
const _FLOOR_SPOKES: int = 9
const _PANE: float = 1.9
const _WIDTH: float = 0.035
const _COLOR: Color = Color(0.8, 0.66, 1.0, 0.8)

var _tool: SurfaceTool = SurfaceTool.new()


## `width` is half the angle of the cone, in radians.
static func open(source: Node, place: Vector3, way: Vector3, reach: float, width: float, seconds: float) -> void:
	var cracks: CrackedAir = CrackedAir.new()
	cracks._build(reach, width)
	Level.of(source).add_child(cracks)
	cracks.global_transform = SoulLook.aim(place, way, Vector3.ONE)
	cracks._fade(seconds)


func _build(reach: float, width: float) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_pane()
	_build_floor(reach, width)
	mesh = _tool.commit()
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.albedo_color = _COLOR
	material_override = look


## Crooked spokes, and rings of straight pieces between them.
func _build_pane() -> void:
	var middle: Vector3 = Vector3(0.0, _HEIGHT, -_AHEAD)
	var last: Array[Vector3] = []
	var first: Array[Vector3] = []
	for n in _SPOKES + 1:
		var points: Array[Vector3] = first
		if n < _SPOKES:
			points = []
			for step in 4:
				var turn: float = TAU * n / _SPOKES + randf_range(-0.14, 0.14)
				var out: float = _PANE * (step + randf_range(0.6, 1.0)) / 4.0
				points.append(middle + Vector3(cos(turn) * out, sin(turn) * out * 0.62, randf_range(-0.06, 0.06)))
			var from: Vector3 = middle
			for point in points:
				_add_line(from, point, _WIDTH, Vector3.BACK)
				from = point
		if n == 0:
			first = points
		else:
			for step in 3:
				if randf() < 0.75:
					_add_line(last[step], points[step], _WIDTH * 0.7, Vector3.BACK)
		last = points


func _build_floor(reach: float, width: float) -> void:
	for n in _FLOOR_SPOKES:
		var angle: float = lerpf(-width, width, float(n) / (_FLOOR_SPOKES - 1))
		var from: Vector3 = Vector3(0.0, 0.08, 0.0)
		var steps: int = 6
		for step in steps:
			var bent: float = angle + randf_range(-0.07, 0.07)
			var point: Vector3 = Vector3(sin(bent), 0.0, -cos(bent)) * reach * (step + 1.0) / steps + Vector3.UP * 0.08
			_add_line(from, point, _WIDTH * 2.2 * (1.0 - 0.1 * step), Vector3.UP)
			if step > 1 and randf() < 0.6:
				var side: Vector3 = (point - from).cross(Vector3.UP).normalized() * randf_range(-1.1, 1.1)
				_add_line(point, point + side + (point - from) * 0.3, _WIDTH, Vector3.UP)
			from = point


func _add_line(from: Vector3, to: Vector3, width: float, normal: Vector3) -> void:
	var side: Vector3 = (to - from).cross(normal).normalized() * width
	for corner: Vector3 in [from - side, from + side, to + side * 0.5, from - side, to + side * 0.5, to - side * 0.5]:
		_tool.add_vertex(corner)


func _fade(seconds: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(material_override, "albedo_color:a", 0.28, 0.35)
	tween.tween_interval(maxf(seconds - 0.65, 0.1))
	tween.tween_property(material_override, "albedo_color:a", 0.0, 0.3)
	tween.tween_callback(queue_free)
