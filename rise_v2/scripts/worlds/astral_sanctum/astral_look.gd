class_name AstralLook
extends RefCounted
## The colours and materials that only the Astral Sanctum has. Marble that can
## break is mended with veins of gold: that is this world's sign for "this
## breaks".

const GOLD: Color = Color(0.93, 0.68, 0.32)
const CYAN: Color = Color(0.45, 0.88, 1.0)
const ROSE: Color = Color(1.0, 0.72, 0.86)
const DUST: Color = Color(0.74, 0.70, 0.86)

const _SHADE: Color = Color(0.27, 0.23, 0.45)

static var _made: Dictionary = {}


## Pale stone with violet shade. `cracks` above 0 shows the gold veins.
static func get_marble(cracks: float = 0.0, masonry: float = 0.0, is_near: bool = false) -> ShaderMaterial:
	var key: String = "marble %.2f %.2f %s" % [cracks, masonry, is_near]
	if not _made.has(key):
		var marble: ShaderMaterial = WorldLook.make_stone(Color(0.66, 0.61, 0.66), cracks, masonry, 0.0, is_near)
		marble.set_shader_parameter("dark_color", _SHADE)
		marble.set_shader_parameter("crack_color", Color(0.90, 0.62, 0.26))
		_made[key] = marble
	return _made[key]


## The stone of the great ring, which has to show against the sky.
static func get_bright_marble() -> ShaderMaterial:
	if not _made.has("bright"):
		var marble: ShaderMaterial = WorldLook.make_stone(Color(0.86, 0.79, 0.76), 0.35)
		marble.set_shader_parameter("dark_color", Color(0.50, 0.42, 0.56))
		marble.set_shader_parameter("crack_color", Color(0.90, 0.62, 0.26))
		_made["bright"] = marble
	return _made["bright"]


## The rock the islands are made of.
static func get_island_rock() -> ShaderMaterial:
	if not _made.has("rock"):
		var rock: ShaderMaterial = WorldLook.make_stone(Color(0.35, 0.31, 0.53), 0.0, 0.0, 0.0)
		rock.set_shader_parameter("dark_color", Color(0.13, 0.11, 0.27))
		_made["rock"] = rock
	return _made["rock"]


## Old gold: it shines a little by itself, but less than any spell.
static func get_gold() -> StandardMaterial3D:
	if not _made.has("gold"):
		var gold: StandardMaterial3D = StandardMaterial3D.new()
		gold.albedo_color = Color(0.80, 0.56, 0.25)
		gold.roughness = 1.0
		gold.metallic_specular = 0.0
		gold.emission_enabled = true
		gold.emission = Color(0.70, 0.44, 0.16)
		gold.emission_energy_multiplier = 0.30
		_made["gold"] = gold
	return _made["gold"]


## Something that shines. One material for each colour and strength.
static func get_glow(color: Color, energy: float = 1.4) -> StandardMaterial3D:
	var key: String = "glow %s %.2f" % [color.to_html(), energy]
	if not _made.has(key):
		_made[key] = ForestLook.make_glow(color, energy)
	return _made[key]


## Leather and pages.
static func get_books() -> ShaderMaterial:
	return WorldLook.make_stone(Color(0.52, 0.30, 0.42))


static func get_leaf() -> ShaderMaterial:
	return WorldLook.make_stone(Color(0.34, 0.40, 0.66))


static func get_crystal() -> ShaderMaterial:
	if not _made.has("crystal"):
		var crystal: ShaderMaterial = ShaderMaterial.new()
		crystal.shader = preload("res://shaders/astral_crystal.gdshader")
		_made["crystal"] = crystal
	return _made["crystal"]


## The floor of the islands, in the colours of the mood.
static func make_floor(mood: WorldMood) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/astral_ground.gdshader")
	for parameter: String in ["ground_color", "patch_color", "pool_color", "pool_share", "path_color", "worn_color", "steep_color", "vein_color", "vein_shine"]:
		material.set_shader_parameter(parameter, mood.get(parameter))
	return material
