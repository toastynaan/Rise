class_name ThornLook
extends RefCounted
## The thorns of blood of the Martyr Fusion: a crown of them as one mesh, and a
## single thorn that stands up along Y. Drawn with BloodLook.liquid().
##
##   ThornLook.crown(14, 0.9, 0.8, 0.5)    count, radius, length, height
##   ThornLook.thorn()                     1 m high, 0.2 m thick at the foot

static var _thorn: ArrayMesh


static func crown(count: int, radius: float, length: float, height: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in count:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / count)
		var rise: float = 0.25 + 0.55 * (n % 3) / 2.0
		var up: Vector3 = (way + Vector3.UP * rise).normalized()
		var size: float = length * (0.75 + 0.25 * (n % 2))
		var turn: Basis = Basis(Quaternion(Vector3.UP, up)) * Basis.from_scale(Vector3(0.75, size, 0.75))
		tool.append_from(thorn(), 0, Transform3D(turn, way * radius + Vector3.UP * (height + 0.22 * (n % 3))))
	return tool.commit()


static func thorn() -> ArrayMesh:
	if _thorn != null:
		return _thorn
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.1
	cone.height = 1.0
	cone.radial_segments = 7
	cone.rings = 3
	cone.cap_bottom = false
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.append_from(cone, 0, Transform3D(Basis(), Vector3.UP * 0.5))
	_thorn = tool.commit()
	return _thorn
