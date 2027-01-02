class_name LeechGrip
extends MeshInstance3D
## A leech that drinks. Its fat head is pressed to the host and its thin tail whips about.
## A gulp runs down its body with each bite, and it gets fatter. It is the same blood as
## in flight. Visual only. The shader bends it.
##
##   grip.hang(mouth, outward, size, seconds)     every tick while it drinks
##   grip.gulp()                                  with each bite

const _SHADER: Shader = preload("res://schools/blood/leech_swarm/look/leech_grip.gdshader")
const _RINGS: int = 20
const _SIDES: int = 10
const _LENGTH: float = 0.85
const _FATTEST: float = 0.15
const _GULP_TIME: float = 0.4
## How much it grows while it drinks, and how long that takes.
const _FATTER: float = 0.45
const _FULL_AFTER: float = 2.0

static var _shape: ArrayMesh
static var _material: ShaderMaterial

var _gulp_age: float = INF
var _seconds: float = 0.0
## To which side its tail bends, and a number of its own.
var _bend: float = 1.0
var _seed: float = randf() * TAU


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _shape == null:
		_shape = _build()
		_material = ShaderMaterial.new()
		_material.shader = _SHADER
	mesh = _shape
	material_override = _material
	if randf() < 0.5:
		_bend = -1.0


func gulp() -> void:
	_gulp_age = 0.0


## `seconds` is how long it has been drinking. `left` shrinks it, when it crawls in.
func hang(mouth: Vector3, outward: Vector3, size: float, seconds: float, left: float = 1.0) -> void:
	_seconds = seconds
	var full: float = 1.0 + _FATTER * minf(seconds / _FULL_AFTER, 1.0)
	var side: Vector3 = Vector3.UP.cross(outward).normalized()
	var body: Basis = Basis(side * full, Vector3.UP * full, outward * sqrt(full))
	global_transform = Transform3D(body.scaled(Vector3.ONE * size * left), mouth)


func _process(delta: float) -> void:
	_gulp_age += delta
	set_instance_shader_parameter("grip_now", Vector4(_seconds, minf(_gulp_age / _GULP_TIME, 2.0), _bend, _seed))


## Broad at the mouth, fattest right behind it, and then thinner all the way to a point.
static func _get_width(along: float) -> float:
	return _FATTEST * lerpf(0.72, 1.0, smoothstep(0.0, 0.16, along)) * pow(1.0 - along, 0.85)


static func _build() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in _RINGS + 1:
		var along: float = float(ring) / _RINGS
		for n in _SIDES:
			var angle: float = TAU * n / _SIDES
			tool.set_uv(Vector2(float(n) / _SIDES, along))
			tool.add_vertex(Vector3(cos(angle), sin(angle), 0.0) * _get_width(along) + Vector3.BACK * along * _LENGTH)
	for ring in _RINGS:
		for n in _SIDES:
			var next: int = (n + 1) % _SIDES
			var low: int = ring * _SIDES
			var high: int = low + _SIDES
			for corner: int in [low + n, high + n, low + next, low + next, high + n, high + next]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()
