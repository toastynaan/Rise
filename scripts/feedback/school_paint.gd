class_name SchoolPaint
extends RefCounted
## The four paints of each school: dark border, deep, middle and core. Attacks
## are painted with these, one running into the next. See shaders/paint.gdshaderinc.
##
##   SchoolPaint.fill(material, Schools.School.FIRE)
##
## sets the uniforms ink, deep, mid and core of a painted shader. The order
## of the lists is that of Schools.School.
##
## Blade is plain steel: white, silver and near black, with no colour of its own,
## so that a Fusion can give it one. See schools/blade/shared/blade_paint.gd.
##
## Necromancy is black with emerald fire. Its green is fuller than Soul's pale mint.

const _RING_SHADER: Shader = preload("res://shaders/painted_ring.gdshader")

const INK: Array[Color] = [
	Color("15171c"), Color("070a30"), Color("020b08"), Color("3a0903"), Color("0c2c52"), Color("060a3c"),
	Color("14031f"), Color("03261f"), Color("08184e"), Color("1c0005"), Color("4d2c04")]
const DEEP: Array[Color] = [
	Color("797d85"), Color("2f43a1"), Color("214f33"), Color("a8402c"), Color("3f75a5"), Color("2346b8"),
	Color("53277a"), Color("316d5b"), Color("2e53ac"), Color("5d1818"), Color("b08041")]
const MID: Array[Color] = [
	Color("d6d9dd"), Color("8290d4"), Color("63c482"), Color("d2691f"), Color("97cae1"), Color("639dd5"),
	Color("aa68d1"), Color("83d8b4"), Color("72a5d7"), Color("94201c"), Color("e5cc8b")]
const CORE: Array[Color] = [
	Color("f8f8f8"), Color("e9ebf4"), Color("acefc0"), Color("f2e9b6"), Color("eff5f7"), Color("eef3f6"),
	Color("f1dbf0"), Color("e8f6f0"), Color("edf3f6"), Color("c8644e"), Color("f6f4e6")]


static func fill(material: ShaderMaterial, school: int, glow: float = 1.0) -> void:
	material.set_shader_parameter("ink", INK[school])
	material.set_shader_parameter("deep", DEEP[school])
	material.set_shader_parameter("mid", MID[school])
	material.set_shader_parameter("core", CORE[school] * glow)


## The same four paints, mixed from one colour, for what belongs to no school.
static func fill_with(material: ShaderMaterial, color: Color) -> void:
	material.set_shader_parameter("ink", color.darkened(0.86))
	material.set_shader_parameter("deep", color.darkened(0.45))
	material.set_shader_parameter("mid", color)
	material.set_shader_parameter("core", color.lerp(Color.WHITE, 0.75))


## One of the lists as plain numbers for a shader that paints all schools.
static func to_linear(colors: Array[Color]) -> PackedVector3Array:
	var result: PackedVector3Array = PackedVector3Array()
	for color in colors:
		var plain: Color = color.srgb_to_linear()
		result.append(Vector3(plain.r, plain.g, plain.b))
	return result


## A wave over the ground in the manner of a school, for a flat square.
static func ring(school: int) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _RING_SHADER
	material.set_shader_parameter("style", school)
	fill(material, school)
	return material


## Sets a wave up to run once more. `radius` is in meters.
static func start_ring(material: ShaderMaterial, radius: float, strength: float = 1.0, half_angle: float = PI) -> void:
	material.set_shader_parameter("radius", maxf(radius, 0.3))
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("half_angle", half_angle + 0.1)
	material.set_shader_parameter("seed", randf() * 9.0)
	material.set_shader_parameter("progress", 0.0)
