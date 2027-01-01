class_name ArcMesh
extends RefCounted
## A flat band that a shader bends into an arc: for sweeps of a blade and for
## rings. UV.x runs along it from 0 to 1, UV.y across it from 0 (outside) to 1.
## The shader works out the place of each corner from the two.
##
##   visual.mesh = ArcMesh.get_band()

const _STEPS: int = 72
const _LANES: int = 4

static var _band: ArrayMesh


static func get_band() -> ArrayMesh:
	if _band == null:
		_band = _build()
	return _band


static func _build() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for step in _STEPS:
		for lane in _LANES:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var uv: Vector2 = Vector2(float(step + corner.x) / _STEPS, float(lane + corner.y) / _LANES)
				tool.set_normal(Vector3.UP)
				tool.set_uv(uv)
				tool.add_vertex(Vector3(uv.x * 2.0 - 1.0, 0.0, uv.y * 2.0 - 1.0))
	return tool.commit()
