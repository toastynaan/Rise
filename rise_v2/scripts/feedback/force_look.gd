class_name ForceLook
extends RefCounted
## The shapes and materials that Force's effects share: panes of bent air,
## stones, slabs of floor and the line between a hand and what it holds.
##
## Visual only.

const _AIR_SHADER: Shader = preload("res://shaders/force_air.gdshader")
const _BEAM_SHADER: Shader = preload("res://shaders/force_beam.gdshader")
const _GLOW_SHADER: Shader = preload("res://shaders/painted_glow.gdshader")
const _STONE_SHADER: Shader = preload("res://shaders/torn_rock.gdshader")


## Painted light, gold unless a school is given. `power` is how bright it
## burns, from 0 to 1. It is a uniform, so it can be changed later.
static func glow(power: float, school: int = Schools.School.FORCE) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _GLOW_SHADER
	material.set_shader_parameter("power", power)
	SchoolPaint.fill(material, school)
	return material


## Bent air. `bend` is how far it shifts what lies behind it, `rim` how
## much its outline glows.
static func air(bend: float, rim: float) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _AIR_SHADER
	material.set_shader_parameter("bend", bend)
	material.set_shader_parameter("glow", rim)
	return material


## A soft beam for a cylinder. With `taper` it fades toward one end, and
## `pulses` run along it.
static func beam(opacity: float, taper: float, pulses: float = 0.0) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _BEAM_SHADER
	material.set_shader_parameter("opacity", opacity)
	material.set_shader_parameter("taper", taper)
	material.set_shader_parameter("pulses", pulses)
	return material


## Where a cylinder of height 1 must be to reach from `from` to `to`.
static func stretch(from: Vector3, to: Vector3, width: float) -> Transform3D:
	var length: float = maxf(from.distance_to(to), 0.01)
	var along: Vector3 = (to - from) / length
	var side: Vector3 = Vector3.RIGHT
	if absf(along.x) > 0.9:
		side = Vector3.FORWARD
	side = side.cross(along).normalized()
	return Transform3D(Basis(side * width, along * length, side.cross(along) * width), (from + to) * 0.5)


## Torn stone. `veins` is how brightly the gold in its cracks burns.
static func stone(veins: float = 0.6) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _STONE_SHADER
	material.set_shader_parameter("veins", veins)
	return material


## A node that shows `mesh` in `material`. The caller adds it.
static func make_visual(mesh: Mesh, material: Material) -> MeshInstance3D:
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	if material is ShaderMaterial and (material as ShaderMaterial).shader != _STONE_SHADER:
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if material is BaseMaterial3D and (material as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return visual


## A lump of rock about 1 m across, with flat broken faces.
static func make_rock() -> ArrayMesh:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 7
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 7
	ball.rings = 3
	var arrays: Array = ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# Points that share a place must move together, or the rock has cracks.
	var moved: Dictionary = {}
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for corner in corners:
		var key: Vector3i = Vector3i((points[corner] * 100.0).round())
		if not moved.has(key):
			moved[key] = points[corner] * random.randf_range(0.72, 1.15)
		tool.add_vertex(moved[key])
	tool.generate_normals()
	return tool.commit()


## A jagged round slab of floor, `radius` meters wide each way.
static func make_slab(radius: float) -> CylinderMesh:
	var slab: CylinderMesh = CylinderMesh.new()
	slab.top_radius = radius
	slab.bottom_radius = radius * 0.72
	slab.height = 0.9
	slab.radial_segments = 9
	slab.rings = 1
	return slab
