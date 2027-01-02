class_name SpearHead
extends RefCounted
## The shape of the thunderbolt's point: a slender leaf with swept-back corners, and
## a narrower one across it, so that it looks like a spear from every side.
##
##   SpearHead.get_mesh()      points at -Z. Its neck is at 0 and its tip at -1
##   SpearHead.get_paint()

const _SHADER: Shader = preload("res://schools/lightning/lightning_spear/look/spear_head.gdshader")
## Half of the outline: how far out, and how far along.
const _OUTLINE: Array[Vector2] = [
	Vector2(0.0, 0.06), Vector2(1.0, 0.1), Vector2(0.86, -0.16), Vector2(0.52, -0.52), Vector2(0.0, -1.0)]
## How far the edge that crosses it stands out, as a share of the first.
const _CROSS: float = 0.55
## How thick it is along the middle, as a share of how wide it is.
const _THICK: float = 0.2

static var _mesh: ArrayMesh
static var _paint: ShaderMaterial


static func get_mesh() -> ArrayMesh:
	if _mesh == null:
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_blade(tool, Vector3.RIGHT, Vector3.UP)
		_add_blade(tool, Vector3.UP * _CROSS, Vector3.RIGHT)
		_mesh = tool.commit()
	return _mesh


static func get_paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = _SHADER
	return _paint


## Four faces that fall from the ridge in the middle to the edges. UV.x is 0 on the
## ridge and 1 on the edge, UV.y runs from the neck to the tip.
static func _add_blade(tool: SurfaceTool, out: Vector3, over: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		for face: float in [-1.0, 1.0]:
			for n in _OUTLINE.size() - 1:
				var near: Vector2 = _OUTLINE[n]
				var far: Vector2 = _OUTLINE[n + 1]
				var corners: Array[Vector3] = [_ridge(near, over * face), _edge(near, out * side), _edge(far, out * side), _ridge(far, over * face)]
				var spots: Array[Vector2] = [Vector2(0.0, -near.y), Vector2(1.0, -near.y), Vector2(1.0, -far.y), Vector2(0.0, -far.y)]
				for corner: int in [0, 1, 2, 0, 2, 3]:
					tool.set_uv(spots[corner])
					tool.add_vertex(corners[corner])


static func _ridge(point: Vector2, over: Vector3) -> Vector3:
	return over * point.x * _THICK + Vector3.BACK * point.y


static func _edge(point: Vector2, out: Vector3) -> Vector3:
	return out * point.x + Vector3.BACK * point.y
