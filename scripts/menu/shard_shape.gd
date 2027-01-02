class_name ShardShape
extends RefCounted
## A splinter of crystal, one meter to each end, with flat facets that shine by
## themselves. For HeroStage.

const _SIDES: int = 5


static func make(color: Color) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in _SIDES:
		var near: Vector3 = _corner(n)
		var next: Vector3 = _corner(n + 1)
		var tone: float = 0.35 + 0.65 * absf(sin(n * 1.9))
		var lit: Color = color.darkened(0.45).lerp(color.lightened(0.38), tone)
		_add_facet(tool, near, next, Vector3.UP * 1.25, lit)
		_add_facet(tool, next, near, Vector3.DOWN * 0.75, lit.darkened(0.3))
	var mesh: ArrayMesh = tool.commit()
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, paint)
	return mesh


static func _corner(n: int) -> Vector3:
	var around: float = TAU * n / _SIDES
	return Vector3(cos(around) * 0.24, 0.0, sin(around) * 0.18)


static func _add_facet(tool: SurfaceTool, a: Vector3, b: Vector3, tip: Vector3, color: Color) -> void:
	for point: Vector3 in [a, b, tip]:
		tool.set_color(color)
		tool.add_vertex(point)
