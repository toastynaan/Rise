class_name KiLook
extends RefCounted
## The shapes and materials that the Ki school shares, all made in code.
## Visual only.
##
##   fist()         a closed hand, knuckles toward -Z, about 0.3 m wide
##   arm()          a forearm along Z from 0 to -1, to be stretched
##   palm()         an open hand in the XY plane, fingers up, about 1 m tall
##   ghost(0.3)     bright outline, thin middle. The number is how solid
##   print_mat()    for a hand pressed into the floor

const TINT: Color = Color("5aa0ff")
const DEEP: Color = Color(0.13, 0.36, 0.9)
const PALE: Color = Color(0.56, 0.79, 1.0)

static var _fist: ArrayMesh
static var _arm: ArrayMesh
static var _palm: ArrayMesh
## Built once. Eight images may appear in one tick.
static var _body_mesh: Mesh


static func fist() -> ArrayMesh:
	if _fist == null:
		var pieces: MeshPieces = MeshPieces.new()
		pieces.ball(Vector3(0.0, 0.0, 0.05), Vector3(0.15, 0.13, 0.15), PALE)
		for n in 4:
			pieces.ball(Vector3(-0.105 + n * 0.07, 0.04, -0.08), Vector3(0.043, 0.055, 0.07), PALE)
			pieces.ball(Vector3(-0.105 + n * 0.07, -0.05, -0.07), Vector3(0.04, 0.05, 0.06), PALE)
		pieces.ball(Vector3(0.12, -0.05, -0.02), Vector3(0.045, 0.045, 0.1), PALE)
		_fist = pieces.commit()
	return _fist


static func arm() -> ArrayMesh:
	if _arm == null:
		_arm = SoulLook.lathe(PackedVector2Array([Vector2(0.085, -1.0), Vector2(0.105, -0.75), Vector2(0.075, -0.4), Vector2(0.03, 0.0)]), 10)
	return _arm


static func palm() -> ArrayMesh:
	if _palm == null:
		var pieces: MeshPieces = MeshPieces.new()
		pieces.ball(Vector3(0.0, -0.12, 0.0), Vector3(0.27, 0.3, 0.09), PALE)
		var tips: Array[float] = [0.42, 0.55, 0.52, 0.36]
		for n in 4:
			var x: float = -0.19 + n * 0.125
			pieces.rod(Vector3(x, 0.05, 0.0), Vector3(x * 1.35, tips[n], 0.0), 0.062, PALE, 0.045)
			pieces.ball(Vector3(x * 1.35, tips[n], 0.0), Vector3.ONE * 0.047, PALE)
		pieces.rod(Vector3(0.18, -0.2, 0.0), Vector3(0.46, 0.08, 0.0), 0.07, PALE, 0.05)
		pieces.ball(Vector3(0.46, 0.08, 0.0), Vector3.ONE * 0.052, PALE)
		_palm = pieces.commit()
	return _palm


static func ghost(body: float, is_single: bool = true) -> ShaderMaterial:
	var material: ShaderMaterial = SoulLook.ghost_material(is_single)
	material.set_shader_parameter("deep", DEEP)
	material.set_shader_parameter("pale", PALE)
	material.set_shader_parameter("body", body)
	material.set_shader_parameter("outline", 0.8)
	material.set_shader_parameter("fray", Vector2(-9.0, -8.0))
	material.set_shader_parameter("near_fade", Vector2(0.9, 2.4))
	material.set_shader_parameter("single_strength", 1.0)
	return material


static func print_mat() -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.05, 0.12, 0.3, 0.75)
	return material


static func flow() -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/ki_flow.gdshader")
	return material


## A mannequin of inner power, standing at `place`.
static func body(solid: float) -> MeshInstance3D:
	var look: ShaderMaterial = ghost(solid)
	look.set_shader_parameter("fray", Vector2(-0.3, 0.35))
	look.set_shader_parameter("arm_swing", 0.9)
	look.set_shader_parameter("leg_swing", 0.5)
	look.set_shader_parameter("single_walk", 1.3)
	if _body_mesh == null:
		_body_mesh = MannequinMesh.build(MannequinSpec.ALL_PARTS)
	return SoulLook.show(_body_mesh, look)
