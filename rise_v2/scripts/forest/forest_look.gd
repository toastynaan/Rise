class_name ForestLook
extends RefCounted
## The shared materials of the forest, each made once, in the colours of the
## mood the forest is in. See ForestMood and ForestWeather.

const _BARK: Shader = preload("res://shaders/bark.gdshader")
const _LEAVES: Shader = preload("res://shaders/leaves.gdshader")
const _ROCK: Shader = preload("res://shaders/rock.gdshader")
const _GROUND: Shader = preload("res://shaders/forest_ground.gdshader")
const _GRASS: Shader = preload("res://shaders/grass.gdshader")
const _WATER: Shader = preload("res://shaders/river_water.gdshader")

## The colours the UI uses for "go here". The same as UiKit.GOLD.
const GOLD: Color = Color("f4c566")
const CORAL: Color = Color("f08a5c")

static var _made: Dictionary = {}


static func get_bark() -> ShaderMaterial:
	return _make(&"bark", _BARK)


static func get_leaves() -> ShaderMaterial:
	return _make(&"leaves", _LEAVES)


static func get_rock() -> ShaderMaterial:
	return _make(&"rock", _ROCK)


## Rock with the pale cracks that mean "this can break". The same on
## everything that breaks.
static func get_cracked_rock() -> ShaderMaterial:
	var material: ShaderMaterial = _make(&"cracked_rock", _ROCK)
	material.set_shader_parameter("cracks", 1.0)
	material.set_shader_parameter("moss", 0.5)
	return material


## Plain flat colour in the light of the forest, for wood and mushrooms.
static func get_flat(color: Color) -> ShaderMaterial:
	var material: ShaderMaterial = _make(StringName("flat" + color.to_html()), _ROCK)
	material.set_shader_parameter("rock_color", color)
	material.set_shader_parameter("dark_color", color.darkened(0.55))
	material.set_shader_parameter("moss", 0.0)
	return material


static func get_ground() -> ShaderMaterial:
	return _make(&"ground", _GROUND)


static func get_grass() -> ShaderMaterial:
	return _make(&"grass", _GRASS)


static func get_flowers() -> ShaderMaterial:
	var material: ShaderMaterial = _make(&"flowers", _GRASS)
	material.set_shader_parameter("grouping", 0.62)
	material.set_shader_parameter("shine", 0.5)
	return material


static func get_water() -> ShaderMaterial:
	return _make(&"water", _WATER)


## Gives every material the colours of a mood.
static func set_mood(mood: ForestMood) -> void:
	_paint(get_ground(), {"earth_color": mood.earth_color, "moss_color": mood.moss_color, "path_color": mood.path_color, "worn_color": mood.worn_color})
	_paint(get_grass(), {"root_color": mood.grass_root, "tip_color": mood.grass_tip})
	_paint(get_flowers(), {"root_color": mood.grass_root, "tip_color": mood.flower_color})
	_paint(get_leaves(), {"deep_color": mood.leaf_deep, "tip_color": mood.leaf_tip})
	_paint(get_water(), {"water_color": mood.water_color, "shallow_color": mood.shallow_color, "gleam_color": mood.gleam_color})
	for rock: ShaderMaterial in [get_rock(), get_cracked_rock()]:
		_paint(rock, {"moss_color": mood.moss_color})


static func _paint(material: ShaderMaterial, colors: Dictionary) -> void:
	for parameter: String in colors:
		material.set_shader_parameter(parameter, colors[parameter])


static func _make(key: StringName, shader: Shader) -> ShaderMaterial:
	if not _made.has(key):
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = shader
		_made[key] = material
	return _made[key]


## Something that shines in the dark, such as a rune or a key.
static func make_glow(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material
