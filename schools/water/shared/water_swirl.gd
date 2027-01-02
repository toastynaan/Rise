class_name WaterSwirl
extends MeshInstance3D
## A band of water that runs in a circle: the ring of Water Pulse, the ribbons around a
## Water Orb, a whirlpool. Visual only.
##
##   var swirl: WaterSwirl = WaterSwirl.make(1.2, 0.5, 0.8)    radius, width, turns a second
##   add_child(swirl)
##   swirl.show_at(radius, width)                              as it grows
##   swirl.let_go(0.3)                                         it tears and is gone
##
## It lies flat. Turn the node to tilt it. set_ribbons(2) makes it two ribbons with
## pointed ends.

const _SHADER: Shader = preload("res://schools/water/shared/swirl.gdshader")
const _STEPS: int = 64
const _ROWS: int = 4

static var _ring: ArrayMesh
static var _paint: ShaderMaterial


static func make(radius: float, wide: float, spin: float, dark: float = 0.0) -> WaterSwirl:
	var swirl: WaterSwirl = WaterSwirl.new()
	if _ring == null:
		_ring = _build()
		_paint = ShaderMaterial.new()
		_paint.shader = _SHADER
	swirl.mesh = _ring
	swirl.material_override = _paint
	swirl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	swirl.extra_cull_margin = 16.0
	swirl.set_instance_shader_parameter(&"spin", spin)
	swirl.set_instance_shader_parameter(&"seed", randf())
	swirl.set_instance_shader_parameter(&"dark", dark)
	swirl.show_at(radius, wide)
	return swirl


func show_at(radius: float, wide: float) -> void:
	set_instance_shader_parameter(&"radius", radius)
	set_instance_shader_parameter(&"wide", wide)


func set_ribbons(count: int) -> void:
	set_instance_shader_parameter(&"ribbons", float(count))


## How high its middle stands over its borders, in meters.
func set_swell(height: float) -> void:
	set_instance_shader_parameter(&"swell", height)


func set_torn(share: float) -> void:
	set_instance_shader_parameter(&"torn", share)


## It stays where it is, tears and is gone.
func let_go(seconds: float) -> void:
	if get_parent() != Level.of(self):
		reparent(Level.of(self))
	var tween: Tween = create_tween()
	tween.tween_method(set_torn, 0.0, 1.0, seconds)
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
				tool.add_vertex(Vector3(cos(uv.x * TAU), 0.0, sin(uv.x * TAU)))
	return tool.commit()
