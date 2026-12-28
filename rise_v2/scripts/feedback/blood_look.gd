class_name BloodLook
extends RefCounted
## The shapes and materials that Blood's effects share. The blood on the
## floor is drawn by BloodSplats and SpilledBlood instead.
##
## Visual only. See also BloodFx for short effects.

const LIGHT: Color = Color(1.0, 0.2, 0.16)
const MIST: Color = Color(0.5, 0.02, 0.035)
const _LIQUID: Shader = preload("res://shaders/blood_liquid.gdshader")

static var _drop: SphereMesh
static var _leech: ArrayMesh


## Wet blood for a solid shape. See the shader for `wobble` and `wriggle`.
static func liquid(wobble: float = 0.0, wriggle: float = 0.0, glow: float = 0.2) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _LIQUID
	material.set_shader_parameter("wobble", wobble)
	material.set_shader_parameter("wriggle", wriggle)
	material.set_shader_parameter("glow", glow)
	return material


## A node that shows `mesh` in `material`, with no shadow. The caller adds
## it.
static func make_visual(mesh: Mesh, material: Material) -> MeshInstance3D:
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return visual


## A drop 1 m across, to be scaled.
static func get_drop() -> SphereMesh:
	if _drop == null:
		_drop = SphereMesh.new()
		_drop.radius = 0.5
		_drop.height = 1.0
		_drop.radial_segments = 12
		_drop.rings = 6
	return _drop


## A spear of blood that points along -Z: a long head, and a tail that
## thins out behind it. About 2 m long and 0.2 m thick.
static func make_lance() -> Node3D:
	var lance: Node3D = Node3D.new()
	var material: ShaderMaterial = liquid(0.012, 0.0, 0.3)
	lance.add_child(_make_cone(0.13, 1.1, -0.55, -1.0, material))
	lance.add_child(_make_cone(0.13, 1.5, 0.75, 1.0, material))
	lance.add_child(ShotTrail.make(Schools.School.BLOOD, 0.34, 3.4))
	return lance


## A fat worm 1 m long that lies along -Z, thick near its head.
static func get_leech() -> ArrayMesh:
	if _leech == null:
		_leech = _build_leech()
	return _leech


static func _make_cone(width: float, length: float, z: float, way: float, material: Material) -> MeshInstance3D:
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = width
	cone.height = length
	cone.radial_segments = 10
	cone.rings = 8
	cone.cap_bottom = false
	var visual: MeshInstance3D = make_visual(cone, material)
	visual.rotation.x = PI * 0.5 * way
	visual.position.z = z
	return visual


## The leech runs along Y while it is built, which is the way the shader
## bends it. LeechBody turns it.
static func _build_leech() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS: int = 10
	const SIDES: int = 8
	for ring in RINGS + 1:
		var along: float = float(ring) / RINGS
		var width: float = 0.17 * pow(sin(PI * pow(along, 0.7)), 0.7)
		for side in SIDES:
			var angle: float = TAU * side / SIDES
			tool.add_vertex(Vector3(cos(angle) * width, along - 0.5, sin(angle) * width))
	for ring in RINGS:
		for side in SIDES:
			var next: int = (side + 1) % SIDES
			var low: int = ring * SIDES
			var high: int = low + SIDES
			for corner: int in [low + side, low + next, high + side, low + next, high + next, high + side]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()
