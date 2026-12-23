class_name GhostSteel
extends RefCounted
## The shapes and the material of Death Warrant's blades, made in code.
## Both meshes carry in UV.x how near a point is to the sharp edge.
##
##   GhostSteel.sword()      1.25 m long, point toward -Z
##   GhostSteel.scythe()     shaft along Z, the blade curves toward -X
##   GhostSteel.material()   for a PooledBatch. See hanging_blade.gdshader

const _SHADER: Shader = preload("res://shaders/hanging_blade.gdshader")
const _STEPS: int = 10

static var _sword: ArrayMesh
static var _scythe: ArrayMesh
static var _look: ShaderMaterial


static func material() -> ShaderMaterial:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = _SHADER
	return _look


static func sword() -> ArrayMesh:
	if _sword == null:
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Two blades crossed, so that it shows from every side.
		for turn: float in [0.0, PI * 0.5]:
			var side: Vector3 = Vector3.RIGHT.rotated(Vector3.BACK, turn)
			for way: float in [-1.0, 1.0]:
				_quad(tool, [Vector3.BACK * 0.12, side * way * 0.075 + Vector3.BACK * 0.12, side * way * 0.06 - Vector3.BACK * 0.66, -Vector3.BACK * 0.85], [0.0, 1.0, 1.0, 1.0])
				_quad(tool, [Vector3.BACK * 0.12, side * way * 0.22 + Vector3.BACK * 0.1, side * way * 0.2 + Vector3.BACK * 0.18, Vector3.BACK * 0.18], [0.3, 0.9, 0.9, 0.3])
				_quad(tool, [Vector3.BACK * 0.18, side * way * 0.03 + Vector3.BACK * 0.18, side * way * 0.03 + Vector3.BACK * 0.42, Vector3.BACK * 0.42], [0.2, 0.6, 0.6, 0.2])
		_sword = tool.commit()
	return _sword


static func scythe() -> ArrayMesh:
	if _scythe == null:
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side: Vector3 in [Vector3.RIGHT, Vector3.UP]:
			_quad(tool, [side * -0.025 - Vector3.BACK * 0.8, side * 0.025 - Vector3.BACK * 0.8, side * 0.025 + Vector3.BACK * 0.9, side * -0.025 + Vector3.BACK * 0.9], [0.4, 0.6, 0.6, 0.4])
		for n in _STEPS:
			var from: float = float(n) / _STEPS
			var to: float = float(n + 1) / _STEPS
			_quad(tool, [_on_blade(from, 0.0), _on_blade(from, 1.0), _on_blade(to, 1.0), _on_blade(to, 0.0)], [0.0, 1.0, 1.0, 0.0])
		_scythe = tool.commit()
	return _scythe


## `along` runs from the shaft to the point, `inward` to the sharp side.
static func _on_blade(along: float, inward: float) -> Vector3:
	var width: float = 0.2 * (1.0 - along * along)
	return Vector3(-1.15 * along, 0.0, -0.8 + 0.5 * along * along + width * inward)


static func _quad(tool: SurfaceTool, corners: Array[Vector3], edges: Array[float]) -> void:
	for n: int in [0, 1, 2, 0, 2, 3]:
		tool.set_uv(Vector2(edges[n], 0.0))
		tool.add_vertex(corners[n])
