class_name NovaWave
extends MeshInstance3D
## The wall of blood that a BloodRingWave pushes outward. Visual only.
##
##   var wave: NovaWave = NovaWave.new()
##   add_child(wave)
##   wave.show_at(radius)      every frame
##   wave.break_up()           it falls into drops and is gone

const _SHADER: Shader = preload("res://schools/blood/blood_nova/look/nova_wave.gdshader")
const _HEIGHT: float = 1.0
const _BREAK_TIME: float = 0.2
const _STEPS: int = 72
const _ROWS: int = 5

static var _band: ArrayMesh

var _material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	if _band == null:
		_band = _build()
	mesh = _band
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16.0
	_material.shader = _SHADER
	_material.render_priority = 2
	_material.set_shader_parameter("seed", randf() * 20.0)
	_material.set_shader_parameter("height", _HEIGHT)
	material_override = _material
	show_at(0.1)


func show_at(radius: float) -> void:
	_material.set_shader_parameter("radius", radius)


func break_up() -> void:
	if get_parent() != Level.of(self):
		reparent(Level.of(self))
	var tween: Tween = create_tween()
	tween.tween_method(func(torn: float) -> void: _material.set_shader_parameter("torn", torn), 0.0, 1.0, _BREAK_TIME)
	tween.tween_callback(queue_free)


static func _build() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for step in _STEPS:
		for row in _ROWS:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var uv: Vector2 = Vector2(float(step + corner.x) / _STEPS, float(row + corner.y) / _ROWS)
				tool.set_uv(uv)
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3(cos(uv.x * TAU), uv.y, sin(uv.x * TAU)))
	return tool.commit()
