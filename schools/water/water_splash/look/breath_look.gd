class_name BreathLook
extends Node3D
## The cold wind of Frost Breath: two cones of brush strokes that race away from the
## mouth, and flakes that fly with them. It blows along -Z. Visual only.

const _SHADER: Shader = preload("res://schools/water/water_splash/look/breath.gdshader")
const _STEPS: int = 20
const _ROWS: int = 6
## Each cone: its width and its length as a share of the breath, and its speed.
const _CONES: Array[Vector3] = [Vector3(1.0, 1.0, 1.0), Vector3(0.55, 0.9, 1.5)]
const _FLAKES_A_SECOND: float = 90.0
const _FADE: float = 0.22

var _reach: float = 4.0
var _half_angle: float = 0.6
var _looks: Array[ShaderMaterial] = []
var _due: float = 0.0
var _is_over: bool = false


static func make(reach: float, half_angle: float) -> BreathLook:
	var look: BreathLook = BreathLook.new()
	look._reach = reach
	look._half_angle = half_angle
	return look


func _ready() -> void:
	for cone: Vector3 in _CONES:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _SHADER
		material.set_shader_parameter("speed", cone.z)
		material.set_shader_parameter("meters", _reach * cone.y)
		material.set_shader_parameter("opacity", 0.0)
		var part: MeshInstance3D = MeshInstance3D.new()
		part.mesh = _build(_reach * cone.y, minf(_half_angle, 1.0) * cone.x)
		part.material_override = material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
		_looks.append(material)
	_fade(1.0, 0.1)


func _process(delta: float) -> void:
	if _is_over:
		return
	_due += _FLAKES_A_SECOND * delta
	var drops: ShedBatch = WaterShed.of(self).drops
	while _due >= 1.0:
		_due -= 1.0
		var aside: Vector3 = Vector3(randf_range(-1.0, 1.0) * tan(minf(_half_angle, 1.0)), randf_range(-0.22, 0.22), -1.0)
		var way: Vector3 = (global_basis * aside).normalized()
		drops.add(global_position + way * randf_range(0.3, _reach * 0.6), way * randf_range(5.0, 12.0) + Vector3.UP * randf_range(0.5, 2.5), randf_range(0.012, 0.032))


## It stays where it is, and blows out.
func let_go() -> void:
	_is_over = true
	reparent(Level.of(self))
	_fade(0.0, _FADE)
	create_tween().tween_callback(queue_free).set_delay(_FADE)


func _fade(to: float, seconds: float) -> void:
	for look in _looks:
		create_tween().tween_property(look, "shader_parameter/opacity", to, seconds)


## A flat cone that opens along -Z. UV.x goes around once, UV.y from the mouth out.
static func _build(length: float, angle: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for step in _STEPS:
		for row in _ROWS:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var uv: Vector2 = Vector2(float(step + corner.x) / _STEPS, float(row + corner.y) / _ROWS)
				var out: float = length * uv.y
				var wide: float = 0.1 + out * tan(angle)
				tool.set_uv(uv)
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3(cos(uv.x * TAU) * wide, sin(uv.x * TAU) * minf(wide * 0.42, 0.85), -out))
	return tool.commit()
