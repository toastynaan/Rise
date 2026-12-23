class_name SoulLook
extends RefCounted
## The shapes and materials that the Soul school shares, all made in code.
## Visual only.
##
##   lathe(profile)    a round shape along Z, from points of (radius, z)
##   wisp()            a drop with a tail, nose toward -Z, about 1 m long
##   shard()           a thin crystal, point toward -Z, about 1 m long
##   ghost_material()  bright outline, thin middle. Set its uniforms

const TINT: Color = Color(0.36, 0.95, 0.7)
const DEEP: Color = Color(0.2, 0.72, 0.54)
const _GHOST: Shader = preload("res://shaders/soul_ghost.gdshader")
const _WISP: Shader = preload("res://shaders/soul_wisp.gdshader")
const _THREAD: Shader = preload("res://shaders/soul_thread.gdshader")

static var _wisp: ArrayMesh
static var _shard: ArrayMesh
static var _wisp_look: ShaderMaterial


static func wisp() -> ArrayMesh:
	if _wisp == null:
		_wisp = lathe(PackedVector2Array([Vector2(0.0, -0.21), Vector2(0.08, -0.19), Vector2(0.135, -0.13), Vector2(0.16, -0.04), Vector2(0.15, 0.07), Vector2(0.115, 0.2), Vector2(0.075, 0.36), Vector2(0.035, 0.56), Vector2(0.0, 0.85)]), 12)
	return _wisp


static func shard() -> ArrayMesh:
	if _shard == null:
		_shard = lathe(PackedVector2Array([Vector2(0.0, -0.5), Vector2(0.09, -0.12), Vector2(0.075, 0.05), Vector2(0.0, 0.5)]), 4)
	return _shard


## One material for every wisp and shard. The batch sets colour and strength.
static func wisp_material() -> ShaderMaterial:
	if _wisp_look == null:
		_wisp_look = _make(_WISP)
	return _wisp_look


static func ghost_material(is_single: bool = false) -> ShaderMaterial:
	var material: ShaderMaterial = _make(_GHOST)
	material.set_shader_parameter("is_single", is_single)
	return material


static func thread_material() -> ShaderMaterial:
	return _make(_THREAD)


static func show(mesh: Mesh, material: Material) -> MeshInstance3D:
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return visual


## Points something with its nose at -Z along `way`.
static func aim(place: Vector3, way: Vector3, size: Vector3) -> Transform3D:
	var up: Vector3 = Vector3.UP
	if absf(way.normalized().y) > 0.98:
		up = Vector3.RIGHT
	if way.length_squared() < 0.0001:
		way = Vector3.FORWARD
	return Transform3D(Basis.looking_at(way, up) * Basis.from_scale(size), place)


## Turns a line of (radius, z) points around the Z axis. UV.y runs from 0 at
## the first point to 1 at the last.
static func lathe(profile: PackedVector2Array, sides: int) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in profile.size() - 1:
		for side in sides:
			var a: Array = _corner(profile, row, side, sides)
			var b: Array = _corner(profile, row, side + 1, sides)
			var c: Array = _corner(profile, row + 1, side, sides)
			var d: Array = _corner(profile, row + 1, side + 1, sides)
			for corner: Array in [a, b, c, b, d, c]:
				tool.set_uv(corner[1])
				tool.set_smooth_group(0)
				tool.add_vertex(corner[0])
	tool.index()
	tool.generate_normals()
	return tool.commit()


static func _corner(profile: PackedVector2Array, row: int, side: int, sides: int) -> Array:
	var turn: float = TAU * (side % sides) / sides
	var point: Vector2 = profile[row]
	return [Vector3(cos(turn) * point.x, sin(turn) * point.x, point.y), Vector2(0.0, float(row) / (profile.size() - 1))]


static func _make(shader: Shader) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	return material
