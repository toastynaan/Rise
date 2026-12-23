class_name CrimsonShapes
extends RefCounted
## The shapes that Crimson Edge makes of blood: needles, long blades and
## the guillotine. All point along -Z, except the guillotine, whose edge
## hangs down along -Y.
##
##   CrimsonShapes.get_needle()                a thin spike 1 m long
##   CrimsonShapes.make_blade()                a blade 1 m long, to be scaled
##   CrimsonShapes.make_guillotine(w, h)       a slab with a slanted edge
##   CrimsonShapes.tint_arc(arc)               turns a BladeArc red
##
## Visual only.

const EDGE: Color = Color(1.0, 0.15, 0.13)
const _TAIL: Color = Color(0.5, 0.01, 0.03)
const _SIDES: int = 6
const _BLADE_SHADER: Shader = preload("res://shaders/blood_blade.gdshader")
## Depth of the guillotine at its top, in meters. The edge is sharp.
const _SLAB_DEPTH: float = 0.26

static var _needle: ArrayMesh
static var _blade: ArrayMesh
static var _edge_material: StandardMaterial3D


static func get_needle() -> ArrayMesh:
	if _needle == null:
		_needle = _build_spike(0.035, 0.035, 0.7)
	return _needle


## Broad and thin, with a bright edge down its middle. Scale X for the
## width, Y for the thickness and Z for the length.
static func make_blade() -> Node3D:
	if _blade == null:
		_blade = _build_spike(0.5, 0.5, 0.25)
	var root: Node3D = Node3D.new()
	root.add_child(BloodLook.make_visual(_blade, BloodLook.liquid(0.0, 0.0, 0.9)))
	var core: MeshInstance3D = BloodLook.make_visual(_blade, get_edge_material())
	core.scale = Vector3(0.12, 1.3, 1.02)
	root.add_child(core)
	return root


## `width` and `height` in meters. The origin is the middle of the edge.
static func make_guillotine(width: float, height: float) -> Node3D:
	var root: Node3D = Node3D.new()
	var slant: float = height * 0.3
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _BLADE_SHADER
	root.add_child(BloodLook.make_visual(_build_slab(width, height, slant), material))
	var line: MeshInstance3D = BloodLook.make_visual(SlashFlash.get_line_mesh(), get_edge_material())
	line.basis = Basis.looking_at(Vector3(width, -slant, 0.0).normalized(), Vector3.BACK).scaled_local(Vector3(0.09, 0.09, Vector2(width, slant).length() * 1.06))
	root.add_child(line)
	return root


static func tint_arc(arc: BladeArc) -> void:
	var material: ShaderMaterial = arc.material_override
	material.set_shader_parameter("color", EDGE)
	material.set_shader_parameter("tail_color", _TAIL)


static func get_edge_material() -> StandardMaterial3D:
	if _edge_material == null:
		_edge_material = StandardMaterial3D.new()
		_edge_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_edge_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_edge_material.albedo_color = EDGE
	return _edge_material


## Two cones back to back, `width` and `height` thick where they meet.
## `tail` is the share of the length behind that place.
static func _build_spike(width: float, height: float, tail: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array[Vector3] = []
	for n in _SIDES:
		var angle: float = TAU * n / _SIDES
		ring.append(Vector3(cos(angle) * width, sin(angle) * height, 0.5 - tail))
	for n in _SIDES:
		var next: int = (n + 1) % _SIDES
		for corner: Vector3 in [ring[next], ring[n], Vector3(0.0, 0.0, 0.5), ring[n], ring[next], Vector3(0.0, 0.0, -0.5)]:
			tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


## A wedge that is thick at the top and sharp at its slanted edge. UV.y is
## the height above the edge, from 0 to 1.
static func _build_slab(width: float, height: float, slant: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var half: float = width * 0.5
	for side: float in [1.0, -1.0]:
		for corner: Vector2 in [Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0)]:
			tool.set_uv(Vector2(corner.x * 0.5 + 0.5, corner.y))
			var low: float = -corner.x * slant * 0.5
			tool.add_vertex(Vector3(corner.x * half * side, lerpf(low * side, height, corner.y), _SLAB_DEPTH * 0.5 * corner.y * side))
	tool.generate_normals()
	return tool.commit()
