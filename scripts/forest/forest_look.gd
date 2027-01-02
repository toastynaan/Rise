class_name ForestLook
extends RefCounted
## The shared materials of the forest, each made once, in the colours of the
## mood the forest is in. See ForestMood and ForestWeather.

const _BARK: Shader = preload("res://shaders/bark.gdshader")
const _LEAVES: Shader = preload("res://shaders/leaves.gdshader")
const _LEAVES_NEAR: Shader = preload("res://shaders/leaves_near.gdshader")
const _ROCK: Shader = preload("res://shaders/rock.gdshader")
const _PROP: Shader = preload("res://shaders/prop.gdshader")
const _GROUND: Shader = preload("res://shaders/forest_ground.gdshader")
const _GRASS: Shader = preload("res://shaders/grass.gdshader")
const _WATER: Shader = preload("res://shaders/river_water.gdshader")

## The colours the UI uses for "go here". The same as UiKit.GOLD.
const GOLD: Color = Color("f4c566")
const CORAL: Color = Color("f08a5c")
## Gold in front of a bright sky.
const SUN_GOLD: Color = Color("ffa51f")

const _CRACKS: Color = Color(0.26, 0.19, 0.15)

## The textures a plain colour can have, by their number in
## shaders/psx/surface.gdshaderinc.
const WOOD: int = 4
const PLANKS: int = 7
const CLOTH: int = 8
const METAL: int = 10
const PLASTER: int = 16

static var _made: Dictionary = {}


static func get_bark() -> ShaderMaterial:
	return _make(&"bark", _BARK)


## Leaves that are near fade in front of the camera and give way to the
## player. Leaves far off cost less.
static func get_leaves(is_near: bool) -> ShaderMaterial:
	if is_near:
		return _make(&"leaves_near", _LEAVES_NEAR)
	return _make(&"leaves", _LEAVES)


## Leaves in a colour of their own that also shine, for a special tree.
static func make_blossom(deep: Color, tip: Color, shine: float) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _LEAVES
	_paint(material, {"deep_color": deep, "mid_color": deep.lerp(tip, 0.5), "tip_color": tip, "shine": shine})
	return material


static func get_rock() -> ShaderMaterial:
	return _make(&"rock", _ROCK)


## Rock with the dark cracks that mean "this can break". The same on
## everything that breaks.
static func get_cracked_rock() -> ShaderMaterial:
	var material: ShaderMaterial = _make(&"cracked_rock", _ROCK)
	material.set_shader_parameter("cracks", 1.0)
	return material


## The laid stones of the old ruins. They break, so they have cracks too.
static func get_ruin() -> ShaderMaterial:
	var material: ShaderMaterial = _make(&"ruin", _ROCK)
	material.set_shader_parameter("cracks", 0.7)
	material.set_shader_parameter("masonry", 1.0)
	return material


## Laid stones that nothing breaks, such as a bridge.
static func get_masonry() -> ShaderMaterial:
	var material: ShaderMaterial = _make(&"masonry", _ROCK)
	material.set_shader_parameter("masonry", 1.0)
	material.set_shader_parameter("moss", 0.35)
	return material


## One colour with the texture of what it is made of, for wood, iron, cloth and
## mushrooms. It fades right in front of the camera.
static func get_flat(color: Color, grain: int = PLASTER) -> ShaderMaterial:
	var material: ShaderMaterial = _make(StringName("flat%d%s" % [grain, color.to_html()]), _PROP)
	material.set_shader_parameter("grain_layer", grain)
	material.set_shader_parameter("rock_color", color)
	material.set_shader_parameter("dark_color", color.darkened(0.45))
	material.set_shader_parameter("moss", 0.0)
	return material


static func get_ground() -> ShaderMaterial:
	return _make(&"ground", _GROUND)


## One material for each plant, because each has a pattern of its own.
static func get_plant(plant: StringName) -> ShaderMaterial:
	return _make(StringName("plant_" + plant), _GRASS)


static func get_water() -> ShaderMaterial:
	return _make(&"water", _WATER)


## Gives every material the colours of a mood.
static func set_mood(mood: ForestMood) -> void:
	var meadow: Dictionary = {"meadow_deep": mood.meadow_deep, "meadow_color": mood.meadow_color, "meadow_light": mood.meadow_light}
	_paint(get_ground(), meadow)
	_paint(get_ground(), {"path_color": mood.path_color, "stone_color": mood.stone_color, "worn_color": mood.worn_color, "shade_share": mood.shade_share})
	for plant: StringName in ForestGrowth.PLANTS:
		_paint(get_plant(plant), meadow)
	for is_near: bool in [true, false]:
		_paint(get_leaves(is_near), {"deep_color": mood.leaf_deep, "mid_color": mood.leaf_mid, "tip_color": mood.leaf_tip})
	_paint(get_bark(), {"bark_color": mood.bark_color, "furrow_color": mood.bark_color.darkened(0.34), "moss_color": mood.meadow_color})
	_paint(get_water(), {"water_color": mood.water_color, "shallow_color": mood.shallow_color, "gleam_color": mood.gleam_color})
	for rock: ShaderMaterial in [get_rock(), get_cracked_rock(), get_ruin(), get_masonry()]:
		_paint(rock, {"rock_color": mood.rock_color, "dark_color": mood.rock_dark, "moss_color": mood.moss_color, "crack_color": _CRACKS, "moss": 1.0})
	# The other worlds paint the same materials. See WorldLook.
	_paint(get_masonry(), {"moss": 0.35})


## Tells the plants where the player's feet are, so that they give way.
static func set_walker(place: Vector3) -> void:
	get_leaves(true).set_shader_parameter("walker", place)
	for plant: StringName in ForestGrowth.PLANTS:
		get_plant(plant).set_shader_parameter("walker", place)


static func _paint(material: ShaderMaterial, colors: Dictionary) -> void:
	for parameter: String in colors:
		material.set_shader_parameter(parameter, colors[parameter])


static func _make(key: StringName, shader: Shader) -> ShaderMaterial:
	if not _made.has(key):
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = shader
		_made[key] = material
	return _made[key]


## Something that shines, such as a rune or a key.
static func make_glow(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material
