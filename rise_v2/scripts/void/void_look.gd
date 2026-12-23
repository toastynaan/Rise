class_name VoidLook
extends RefCounted
## The shapes and materials that the Void school shares: the mouth of a
## portal, a rift in the floor, a black ball and a seam. Visual only.

const TINT: Color = Color(0.72, 0.3, 1.0)
const CORE: Color = Color(1.0, 0.86, 1.0)
const _MOUTH: Shader = preload("res://shaders/void_mouth.gdshader")
const _FLOOR: Shader = preload("res://shaders/void_floor.gdshader")
const _BALL: Shader = preload("res://shaders/void_ball.gdshader")
const _SEAM: Shader = preload("res://shaders/void_seam.gdshader")

static var _sheet: QuadMesh
static var _plane: PlaneMesh
static var _sphere: SphereMesh


## The mouth of a portal on an upright sheet 2 m wide and high.
static func make_mouth(is_near: bool) -> MeshInstance3D:
	if _sheet == null:
		_sheet = QuadMesh.new()
		_sheet.size = Vector2(2.0, 2.0)
	var material: ShaderMaterial = _make(_MOUTH)
	if not is_near:
		material.set_shader_parameter("rim_color", Color(0.42, 0.2, 0.62))
		material.set_shader_parameter("core_color", Color(0.72, 0.5, 0.9))
		material.set_shader_parameter("rim_width", 0.045)
		material.set_shader_parameter("rim_power", 0.75)
		material.set_shader_parameter("darkness", 0.86)
	return _show(_sheet, material)


## A rift of radius 1 that lies on the floor. Scale it, and set "fade".
static func make_floor(darkness: float = 0.75, spin: float = 1.0) -> MeshInstance3D:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.size = Vector2(2.0, 2.0)
	var material: ShaderMaterial = _make(_FLOOR)
	material.set_shader_parameter("darkness", darkness)
	material.set_shader_parameter("spin", spin)
	return _show(_plane, material)


## A black ball of radius 1.
static func make_ball(glow: float = 1.0) -> MeshInstance3D:
	if _sphere == null:
		_sphere = SphereMesh.new()
		_sphere.radius = 1.0
		_sphere.height = 2.0
		_sphere.radial_segments = 28
		_sphere.rings = 14
	var material: ShaderMaterial = _make(_BALL)
	material.set_shader_parameter("glow", glow)
	return _show(_sphere, material)


## A seam 1 m wide and 1 m long that lies along Z.
static func make_seam() -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE
	return _show(plane, _make(_SEAM))


static func set_value(visual: MeshInstance3D, key: StringName, value: Variant) -> void:
	(visual.material_override as ShaderMaterial).set_shader_parameter(key, value)


static func _make(shader: Shader) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	return material


static func _show(mesh: Mesh, material: Material) -> MeshInstance3D:
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return visual
