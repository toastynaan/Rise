class_name HowlShape
extends RefCounted
## The shape of one wave of a howl: a curved wall that leans outward, 1 m
## from the middle, looking along -Z. HowlWave scales it. See
## howl_wave.gdshader.

const _HALF_ANGLE: float = 0.5
const _LEAN: float = 0.16

static var _cone: ArrayMesh
static var _circle: ArrayMesh
static var _material: ShaderMaterial


static func get_mesh(is_round: bool) -> ArrayMesh:
	if is_round:
		if _circle == null:
			_circle = _make(PI, 64)
		return _circle
	if _cone == null:
		_cone = _make(_HALF_ANGLE, 20)
	return _cone


static func get_material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://shaders/howl_wave.gdshader")
	return _material


static func _make(half_angle: float, steps: int) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in steps:
		var corners: Array[Vector2] = [Vector2(n, 0.0), Vector2(n + 1, 0.0), Vector2(n, 1.0), Vector2(n + 1, 0.0), Vector2(n + 1, 1.0), Vector2(n, 1.0)]
		for corner in corners:
			var share: float = corner.x / steps
			var turn: float = lerpf(-half_angle, half_angle, share)
			var out: float = 1.0 + _LEAN * corner.y
			tool.set_uv(Vector2(share, corner.y))
			tool.add_vertex(Vector3(sin(turn) * out, corner.y, -cos(turn) * out))
	return tool.commit()
