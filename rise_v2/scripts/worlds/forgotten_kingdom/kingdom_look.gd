class_name KingdomLook
extends RefCounted
## The materials of the Forgotten Kingdom that are not in ForestLook or
## WorldLook, and the paint of its ground. Call set_mood() before anything is
## built: the city has its own sandstone in the colours of the mood.
##
##   get_stone()        breaks, and has cracks to show it
##   get_firm_stone()   never breaks

const ROOF: Color = Color(0.72, 0.35, 0.23)
const COPPER: Color = Color(0.40, 0.66, 0.58)
const WOOD: Color = Color(0.52, 0.35, 0.23)
const CLAY: Color = Color(0.78, 0.46, 0.30)
const BRONZE: Color = Color(0.30, 0.23, 0.21)
## Old cloth: brick red, deep teal and ochre.
const CLOTH: Array[Color] = [Color(0.72, 0.23, 0.16), Color(0.14, 0.42, 0.48), Color(0.88, 0.62, 0.22)]
## The light of the caves below.
const COLD: Color = Color(0.30, 0.92, 0.90)

const _GROUND: Shader = preload("res://shaders/forgotten_kingdom_ground.gdshader")
const _COLD_LIGHT: Shader = preload("res://shaders/forgotten_kingdom_cold.gdshader")
const _STONE: Shader = preload("res://shaders/forgotten_kingdom_stone.gdshader")

static var _stone: ShaderMaterial = ShaderMaterial.new()
static var _firm_stone: ShaderMaterial = ShaderMaterial.new()


static func set_mood(mood: WorldMood) -> void:
	for material: ShaderMaterial in [_stone, _firm_stone]:
		material.shader = _STONE
		material.set_shader_parameter("rock_color", mood.rock_color)
		material.set_shader_parameter("dark_color", mood.rock_dark)
		material.set_shader_parameter("plaster_color", mood.rock_color.lerp(Color(0.97, 0.92, 0.82), 0.45))
		material.set_shader_parameter("moss_color", mood.moss_color)
		material.set_shader_parameter("crack_color", mood.crack_color)
		material.set_shader_parameter("moss", mood.moss)
	_stone.set_shader_parameter("cracks", 0.55)
	_firm_stone.set_shader_parameter("cracks", 0.0)
	_firm_stone.set_shader_parameter("plaster", 0.28)


static func get_stone() -> ShaderMaterial:
	return _stone


static func get_firm_stone() -> ShaderMaterial:
	return _firm_stone


static func get_roof() -> ShaderMaterial:
	return WorldLook.make_stone(ROOF, 0.0, 0.0, 0.35, true)


static func get_copper() -> ShaderMaterial:
	return WorldLook.make_stone(COPPER, 0.0, 0.0, 0.0)


## Bronze plates and spikes of the traps. Nothing else is this dark.
static func get_bronze() -> ShaderMaterial:
	return WorldLook.make_stone(BRONZE, 0.0, 0.0, 0.0)


## The seams in a wall that hides something.
static func get_seam() -> StandardMaterial3D:
	return WorldLook.make_glow(ForestLook.SUN_GOLD, 1.7)


## A round curtain of cold light around `radius`, for a hole in the ground.
static func make_cold_curtain(radius: float, height: float, strength: float = 0.55) -> MeshInstance3D:
	var shape: CylinderMesh = CylinderMesh.new()
	shape.bottom_radius = radius
	shape.top_radius = radius * 1.12
	shape.height = height
	shape.radial_segments = 20
	shape.cap_top = false
	shape.cap_bottom = false
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _COLD_LIGHT
	material.set_shader_parameter("cold_color", COLD)
	material.set_shader_parameter("strength", strength)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = shape
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## The ground's own material. The mood's ground, patch and pool colours are the
## three greens of the meadow.
static func make_ground(world: WorldFloor) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _GROUND
	material.set_shader_parameter("paths", world.shape.make_map())
	material.set_shader_parameter("path_color", world.mood.path_color)
	material.set_shader_parameter("plaza_color", world.mood.worn_color)
	material.set_shader_parameter("steep_color", world.mood.steep_color)
	material.set_shader_parameter("vein_color", world.mood.vein_color)
	material.set_shader_parameter("vein_shine", world.mood.vein_shine)
	paint_meadow(material, world.mood)
	return material


static func paint_meadow(material: ShaderMaterial, mood: WorldMood) -> void:
	material.set_shader_parameter("meadow_deep", mood.ground_color)
	material.set_shader_parameter("meadow_color", mood.patch_color)
	material.set_shader_parameter("meadow_light", mood.pool_color)
