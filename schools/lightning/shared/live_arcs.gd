class_name LiveArcs
extends Node3D
## Arcs that crawl over something and never hold still. Visual only.
##
##   var arcs: LiveArcs = LiveArcs.make(ArcShapes.Kind.BALL, 3, 0.1)
##   arcs.scale = Vector3.ONE * radius
##   add_child(arcs)
##
## It shows a few layers. Each one jumps to another shape when its time is up, so
## they do not all change at once.

const _SHADER: Shader = preload("res://schools/lightning/shared/live_arcs.gdshader")

static var _paint: ShaderMaterial

var kind: ArcShapes.Kind = ArcShapes.Kind.BALL
## Seconds that one shape stays.
var beat: float = 0.13
## 0 to 1: how much of it is shown.
var strength: float = 1.0

var _layers: Array[MeshInstance3D] = []
var _left: PackedFloat32Array = PackedFloat32Array()


## `thickness` is half the width of the glow, in meters.
static func make(shape: ArcShapes.Kind, layers: int, thickness: float, seconds: float = 0.13) -> LiveArcs:
	var arcs: LiveArcs = LiveArcs.new()
	arcs.kind = shape
	arcs.beat = seconds
	for n in layers:
		var layer: MeshInstance3D = MeshInstance3D.new()
		layer.material_override = get_paint()
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.extra_cull_margin = 1.0
		layer.set_instance_shader_parameter(&"thickness", thickness)
		arcs._layers.append(layer)
		arcs._left.append(seconds * n / layers)
		arcs.add_child(layer)
	return arcs


static func get_paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = _SHADER
	return _paint


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for n in _layers.size():
		_left[n] -= delta
		if _left[n] <= 0.0:
			_left[n] = beat * randf_range(0.7, 1.4)
			_jump(_layers[n])
		var light: float = clampf(_left[n] / beat, 0.0, 1.0)
		_layers[n].set_instance_shader_parameter(&"light", (0.3 + 0.7 * light) * strength)


func _jump(layer: MeshInstance3D) -> void:
	layer.mesh = ArcShapes.pick(kind)
	match kind:
		ArcShapes.Kind.BALL:
			layer.basis = Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU)
		ArcShapes.Kind.SHAFT:
			layer.basis = Basis(Vector3.BACK, randf() * TAU)
		_:
			layer.basis = Basis(Vector3.UP, randf() * TAU)
