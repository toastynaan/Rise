class_name CryptLight
extends RefCounted
## Shafts of pale light from cracks in the vault. They fall on places worth
## seeing. No lamps, only shapes that shine, so they cost nothing.
##
##   CryptLight.add_shaft(world, Vector2(10, 4), 4.0)

const _HEIGHT: float = 78.0
## The shafts lean, the way the moonlight comes in.
const _LEAN: float = 15.0
const _SHADER: Shader = preload("res://shaders/eternal_crypt_shaft.gdshader")


static func make_light(mood: CryptMood) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	material.set_shader_parameter("light_color", mood.shaft_color)
	material.set_shader_parameter("strength", mood.shaft_strength)
	return material


static func add_shaft(world: EternalCrypt, at: Vector2, radius: float) -> void:
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = radius * 0.35
	cone.bottom_radius = radius
	cone.height = _HEIGHT
	cone.radial_segments = 14
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var turn: Vector3 = Vector3(deg_to_rad(-_LEAN) * 0.5, 0.0, deg_to_rad(_LEAN))
	var middle: Vector3 = world.on_ground(at) + Basis.from_euler(turn).y * _HEIGHT * 0.5
	world.add_mesh(cone, world.shaft_light, middle, turn, false)
