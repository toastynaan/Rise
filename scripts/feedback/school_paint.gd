class_name SchoolPaint
extends RefCounted
## The four paints of each school: ink edge, deep, middle and core. Attacks
## are painted with these in hard bands. See shaders/paint.gdshaderinc.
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
	Color("868c98"), Color("2f3fd0"), Color("0a5c34"), Color("cf2c06"), Color("2c84ca"), Color("1a3df0"),
	Color("64149c"), Color("137f65"), Color("2355dc"), Color("74000f"), Color("d18a16")]
const MID: Array[Color] = [
	Color("e4e8ef"), Color("8496ff"), Color("12db74"), Color("ff7d12"), Color("8adcff"), Color("47a8ff"),
	Color("c455ff"), Color("5cf0ba"), Color("5fb2ff"), Color("d8152d"), Color("ffd96e")]
const CORE: Array[Color] = [
	Color("ffffff"), Color("eef1ff"), Color("8cffb4"), Color("fff09a"), Color("f2fdff"), Color("f2faff"),
	Color("ffdcff"), Color("e8fff6"), Color("f0faff"), Color("ff9c84"), Color("fffbe4")]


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
