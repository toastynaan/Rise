class_name SlashFlash
extends RefCounted
## A painted line of steel that appears where a cut lands and is gone at once.
##
##   SlashFlash.spawn(level, place, 2.0)             at a random slant
##   SlashFlash.along(level, place, way, 2.0)        along `way`
##   SlashFlash.along(level, place, way, 2.0, 0.055, Schools.School.BLOOD)
##
## SlashStrokes draws them all in one batch. Visual only. Removing it changes
## nothing about gameplay.

const COLOR: Color = Color(0.8, 0.87, 1.0)
const _SECONDS: float = 0.22
const THICKNESS: float = 0.055
## The brush is this much wider than `thickness`, and never narrower than this
## many meters to each side.
const _BRUSH: float = 1.9
const _THINNEST: float = 0.075
## The most lines repeat() shows in one physics tick.
const _MAX_REPEATS: int = 4
const _EDGE_SHADER: Shader = preload("res://shaders/steel_edge.gdshader")

static var _line_mesh: ArrayMesh
static var _repeat_tick: int = -1
static var _repeat_count: int = 0


## Shows a cut line through `position`, at a random slant. `length` is in
## meters.
static func spawn(level: Node, position: Vector3, length: float, school: int = Schools.School.BLADE) -> void:
	# Any diagonal, so repeated cuts do not look identical.
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.RIGHT, randf_range(-0.9, 0.9)).rotated(Vector3.UP, randf() * TAU)
	along(level, position, way, length, THICKNESS, school)


## Shows a cut line through `position` that runs along `way`, in the paint of
## `school`.
static func along(level: Node, position: Vector3, way: Vector3, length: float, thickness: float = THICKNESS, school: int = Schools.School.BLADE) -> void:
	if way.length_squared() < 0.0001:
		return
	SlashStrokes.draw(level, position, way.normalized(), length * 1.08, _THINNEST + thickness * _BRUSH, _SECONDS, school)


## Shows that a cut landed again on an enemy standing at `feet`.
static func repeat(source: Node, feet: Vector3, direction: Vector3) -> void:
	var tick: int = Engine.get_physics_frames()
	if tick != _repeat_tick:
		_repeat_tick = tick
		_repeat_count = 0
	_repeat_count += 1
	if _repeat_count > _MAX_REPEATS:
		return
	var side: Vector3 = direction.cross(Vector3.UP) + Vector3.UP * randf_range(0.3, 0.9)
	along(Level.of(source), feet + Vector3.UP * 1.1, side, 2.0)


## A line 1 m long and 1 m thick, pointed at both ends, to be scaled.
static func get_line_mesh() -> ArrayMesh:
	if _line_mesh == null:
		_line_mesh = _build_line_mesh()
	return _line_mesh


static func _build_line_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array[Vector3] = [Vector3(0.5, 0.0, 0.0), Vector3(0.0, 0.5, 0.0), Vector3(-0.5, 0.0, 0.0), Vector3(0.0, -0.5, 0.0)]
	for n in 4:
		for tip: Vector3 in [Vector3(0.0, 0.0, 0.5), Vector3(0.0, 0.0, -0.5)]:
			tool.add_vertex(ring[n])
			tool.add_vertex(ring[(n + 1) % 4])
			tool.add_vertex(tip)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = COLOR
	var edge: ShaderMaterial = ShaderMaterial.new()
	edge.shader = _EDGE_SHADER
	material.next_pass = edge
	tool.set_material(material)
	return tool.commit()
