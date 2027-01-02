class_name PlantShapes
extends RefCounted
## The meshes of the grass and the small flowers, for shaders/grass.gdshader.
## UV.y is 0 at the root and 1 at the tip. UV.x is 0 on a blade, 0.5 on a
## petal and 1 in the heart of a flower.

const _BLADE: float = 0.0
const _PETAL: float = 0.5
const _HEART: float = 1.0


static func make(plant: StringName, is_flower: bool) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if is_flower:
		_add_flowers(tool)
	elif plant == &"tall":
		_add_tuft(tool, 6, 0.42, 0.045, 0.20)
	elif plant == &"far_carpet":
		_add_tuft(tool, 4, 0.17, 0.075, 0.24)
	else:
		_add_tuft(tool, 5, 0.15, 0.036, 0.13)
	return tool.commit()


## Blades that lean out in all directions.
static func _add_tuft(tool: SurfaceTool, blades: int, height: float, width: float, lean: float) -> void:
	for blade in blades:
		var angle: float = TAU * blade / blades + blade * 0.4
		var side: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var out: Vector3 = Vector3(-side.z, 0.0, side.x)
		var tip: Vector3 = out * lean * (0.7 + 0.12 * blade) + Vector3.UP * height * (0.85 + 0.09 * (blade % 4))
		_add_blade(tool, out * lean * 0.4, side * width, tip)


## Three flowers of different heights on thin stems.
static func _add_flowers(tool: SurfaceTool) -> void:
	for n in 3:
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, n * 2.3)
		var foot: Vector3 = way * 0.13 * n
		var top: Vector3 = foot + way * 0.05 + Vector3.UP * (0.36 - 0.07 * n)
		_add_blade(tool, foot, Vector3(0.012, 0.0, 0.0), top - foot)
		_add_blade(tool, foot, way * 0.03, way.rotated(Vector3.UP, 1.2) * 0.14 + Vector3.UP * 0.13)
		_add_petals(tool, top, 0.074 - 0.008 * n, n * 0.5)


## An open cup of six petals.
static func _add_petals(tool: SurfaceTool, top: Vector3, size: float, turn: float) -> void:
	for petal in 6:
		var angle: float = TAU * petal / 6.0 + turn
		var out: Vector3 = Vector3(cos(angle), 0.42, sin(angle)) * size
		var side: Vector3 = Vector3(-sin(angle), 0.0, cos(angle)) * size * 0.36
		for corner: Vector3 in [top, top + out * 0.6 - side, top + out, top, top + out, top + out * 0.6 + side]:
			_add_corner(tool, corner, _PETAL)
		var near: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * size * 0.27
		var next: Vector3 = near.rotated(Vector3.UP, -TAU / 6.0)
		for corner: Vector3 in [Vector3.ZERO, near, next]:
			_add_corner(tool, top + Vector3.UP * size * 0.22 + corner, _HEART)


static func _add_corner(tool: SurfaceTool, corner: Vector3, part: float) -> void:
	tool.set_uv(Vector2(part, 1.0))
	tool.add_vertex(corner)


static func _add_blade(tool: SurfaceTool, root: Vector3, half: Vector3, tip: Vector3) -> void:
	tool.set_uv(Vector2(_BLADE, 0.0))
	tool.add_vertex(root - half)
	tool.set_uv(Vector2(_BLADE, 0.0))
	tool.add_vertex(root + half)
	tool.set_uv(Vector2(_BLADE, 1.0))
	tool.add_vertex(root + tip)
