class_name SlashStrokes
extends Node3D
## Draws every straight cut in the game in one batch. Call SlashFlash, which
## knows how a cut should lie. The oldest gives way to a new one. Visual only.

const _GROUP: StringName = &"slash_strokes"
const _SHADER: Shader = preload("res://shaders/slash_stroke.gdshader")
const _CAPACITY: int = 160
const _PIECES: int = 12

var _batch: MultiMesh
var _material: ShaderMaterial = ShaderMaterial.new()
var _clock: float = 1.0
var _next: int = 0


static func draw(source: Node, middle: Vector3, way: Vector3, length: float, half_width: float, seconds: float, school: int) -> void:
	var strokes: SlashStrokes = source.get_tree().get_first_node_in_group(_GROUP) as SlashStrokes
	if strokes == null:
		strokes = SlashStrokes.new()
		Level.of(source).add_child(strokes)
	strokes._add(middle, way, length, half_width, seconds, school)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_material.shader = _SHADER
	_material.render_priority = 1
	_material.set_shader_parameter("inks", SchoolPaint.to_linear(SchoolPaint.INK))
	_material.set_shader_parameter("deeps", SchoolPaint.to_linear(SchoolPaint.DEEP))
	_material.set_shader_parameter("mids", SchoolPaint.to_linear(SchoolPaint.MID))
	_material.set_shader_parameter("cores", SchoolPaint.to_linear(SchoolPaint.CORE))
	_batch = PooledBatch.add_to(self, _make_ribbon(), _material, _CAPACITY, false)
	_batch.visible_instance_count = _CAPACITY
	for n in _CAPACITY:
		_batch.set_instance_custom_data(n, Color(-10.0, 0.1, 0.0, 0.0))


func _process(delta: float) -> void:
	_clock += delta
	_material.set_shader_parameter("now", _clock)


func _add(middle: Vector3, way: Vector3, length: float, half_width: float, seconds: float, school: int) -> void:
	var along: Vector3 = way * length * 0.5
	var side: Vector3 = along.cross(Vector3.UP)
	if side.length_squared() < 0.0001:
		side = Vector3.RIGHT
	side = side.normalized()
	_batch.set_instance_transform(_next, Transform3D(Basis(along, side, along.cross(side).normalized()), middle))
	_batch.set_instance_color(_next, Color(school, 0.0, 0.0, 1.0))
	_batch.set_instance_custom_data(_next, Color(_clock, seconds, randf(), half_width))
	_next = (_next + 1) % _CAPACITY


func _make_ribbon() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in _PIECES:
		var low: float = -1.0 + 2.0 * n / _PIECES
		var high: float = -1.0 + 2.0 * (n + 1) / _PIECES
		for corner: Vector2 in [Vector2(low, -1.0), Vector2(high, -1.0), Vector2(high, 1.0), Vector2(low, -1.0), Vector2(high, 1.0), Vector2(low, 1.0)]:
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3(corner.x, corner.y, 0.0))
	return tool.commit()
