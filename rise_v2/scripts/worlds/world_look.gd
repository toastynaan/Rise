class_name WorldLook
extends RefCounted
## The shared materials of the worlds below the forest, in the colours of the
## WorldMood that is on.
##
## Plain rock, cracked rock, laid stones and flat colours are the forest's own
## (ForestLook), painted anew. So shrines, chests' arches, boulders and rubble
## fit every world. What a world needs beyond that it makes here:
##
##   WorldLook.make_stone(color)            stone of another colour
##   WorldLook.make_stone(color, 1.0)       the same with cracks: it can break
##   WorldLook.make_glow(color, 2.0)        something that shines
##   WorldLook.get_ground()

const _GROUND: Shader = preload("res://shaders/world_ground.gdshader")
const _ROCK: Shader = preload("res://shaders/rock.gdshader")
const _PROP: Shader = preload("res://shaders/prop.gdshader")

static var _ground: ShaderMaterial
static var _stones: Dictionary = {}


static func get_ground() -> ShaderMaterial:
	if _ground == null:
		_ground = ShaderMaterial.new()
		_ground.shader = _GROUND
	return _ground


## Stone in a colour of its own. Made once for each set of values.
## `is_near` fades it right in front of the camera, for thin or tall things
## that could stand between the camera and the player.
static func make_stone(color: Color, cracks: float = 0.0, masonry: float = 0.0, moss: float = 0.0, is_near: bool = false) -> ShaderMaterial:
	var key: String = "%s %.2f %.2f %.2f %s" % [color.to_html(), cracks, masonry, moss, is_near]
	if not _stones.has(key):
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _ROCK
		if is_near:
			material.shader = _PROP
		material.set_shader_parameter("rock_color", color)
		material.set_shader_parameter("dark_color", color.darkened(0.55))
		material.set_shader_parameter("crack_color", color.darkened(0.8))
		material.set_shader_parameter("cracks", cracks)
		material.set_shader_parameter("masonry", masonry)
		material.set_shader_parameter("moss", moss)
		_stones[key] = material
	return _stones[key]


static func make_glow(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	return ForestLook.make_glow(color, energy)


## Gives every shared material the colours of a mood.
static func set_mood(mood: WorldMood) -> void:
	_paint(get_ground(), {
		"ground_color": mood.ground_color, "patch_color": mood.patch_color, "pool_color": mood.pool_color, "pool_share": mood.pool_share,
		"path_color": mood.path_color, "worn_color": mood.worn_color, "steep_color": mood.steep_color,
		"vein_color": mood.vein_color, "vein_shine": mood.vein_shine, "paving": mood.paving})
	var moss_shares: Dictionary = {ForestLook.get_rock(): 1.0, ForestLook.get_cracked_rock(): 1.0, ForestLook.get_ruin(): 1.0, ForestLook.get_masonry(): 0.35}
	for rock: ShaderMaterial in moss_shares:
		_paint(rock, {"rock_color": mood.rock_color, "dark_color": mood.rock_dark, "moss_color": mood.moss_color, "crack_color": mood.crack_color, "moss": mood.moss * moss_shares[rock]})
	for stone: ShaderMaterial in _stones.values():
		_paint(stone, {"moss_color": mood.moss_color})
	for is_near: bool in [true, false]:
		_paint(ForestLook.get_leaves(is_near), {"deep_color": mood.leaf_deep, "mid_color": mood.leaf_mid, "tip_color": mood.leaf_tip})
	_paint(ForestLook.get_bark(), {"bark_color": mood.bark_color, "furrow_color": mood.bark_color.darkened(0.34), "moss_color": mood.moss_color})


static func _paint(material: ShaderMaterial, values: Dictionary) -> void:
	for parameter: String in values:
		material.set_shader_parameter(parameter, values[parameter])
