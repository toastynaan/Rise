class_name DepthsLook
extends RefCounted
## The materials and colours of The Hollow Depths, each made once.
##
## Every colour means one thing, so the player learns it by playing:
##   VIOLET  a crystal that bursts
##   MINT    a crystal that throws you up
##   AMBER   lamps: somebody was here, this is the way
##   TEAL    the cave's own cold light. Nothing to do with it

const VIOLET: Color = Color(0.46, 0.42, 1.0)
const MINT: Color = Color(0.36, 1.0, 0.68)
const AMBER: Color = Color(1.0, 0.60, 0.22)
const TEAL: Color = Color(0.36, 0.86, 0.92)
const WOOD: Color = Color(0.24, 0.15, 0.11)
const IRON: Color = Color(0.20, 0.21, 0.25)

const _ROCK: Shader = preload("res://shaders/hollow_depths_rock.gdshader")
const _CRYSTAL: Shader = preload("res://shaders/hollow_depths_crystal.gdshader")

static var _made: Dictionary = {}


## The giant rock: walls, pillars and roof. `is_high` has glow-worms.
static func get_giant(is_high: bool = true) -> ShaderMaterial:
	return _get_rock(StringName("giant_%s" % is_high), float(is_high), 0.0)


## The same rock with cracks: it hangs loose.
static func get_loose_rock() -> ShaderMaterial:
	return _get_rock(&"loose", 0.0, 1.0)


static func get_burst_crystal() -> ShaderMaterial:
	return _get_crystal(&"burst", VIOLET, 0.62, 3.6)


static func get_spring_crystal() -> ShaderMaterial:
	return _get_crystal(&"spring", MINT, 0.60, 1.5)


## Small ones that only sparkle, in the cold colour of the cave.
static func get_shard_crystal() -> ShaderMaterial:
	return _get_crystal(&"shard", TEAL, 0.34, 1.1)


static func get_wood() -> ShaderMaterial:
	return ForestLook.get_flat(WOOD)


static func get_iron() -> ShaderMaterial:
	return ForestLook.get_flat(IRON)


static func get_lamp_light() -> Material:
	if not _made.has(&"lamp"):
		_made[&"lamp"] = ForestLook.make_glow(AMBER, 2.6)
	return _made[&"lamp"]


## Paints the giant rock with a mood. Called by HollowDepths.
static func set_mood(mood: WorldMood) -> void:
	for rock: ShaderMaterial in [get_giant(true), get_giant(false), get_loose_rock()]:
		rock.set_shader_parameter("rock_color", mood.rock_dark.lerp(mood.rock_color, 0.35))
		rock.set_shader_parameter("dark_color", mood.rock_dark.darkened(0.35))
		rock.set_shader_parameter("line_color", mood.rock_dark.darkened(0.6))
		rock.set_shader_parameter("edge_color", mood.mist_color)
		rock.set_shader_parameter("haze_color", mood.mist_color)
		rock.set_shader_parameter("roof_color", mood.high_color.darkened(0.3))
		rock.set_shader_parameter("haze_range", Vector2(mood.mist_begins, mood.mist_ends))
		rock.set_shader_parameter("worm_color", mood.mist_color.lerp(Color.WHITE, 0.35))
	get_loose_rock().set_shader_parameter("rock_color", mood.rock_color)


static func _get_rock(key: StringName, worms: float, cracks: float) -> ShaderMaterial:
	if not _made.has(key):
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _ROCK
		material.set_shader_parameter("worms", worms)
		material.set_shader_parameter("cracks", cracks)
		_made[key] = material
	return _made[key]


static func _get_crystal(key: StringName, color: Color, shine: float, tall: float) -> ShaderMaterial:
	if not _made.has(key):
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _CRYSTAL
		material.set_shader_parameter("deep_color", color.darkened(0.78))
		material.set_shader_parameter("mid_color", color.darkened(0.30))
		material.set_shader_parameter("tip_color", color.lerp(Color.WHITE, 0.45))
		material.set_shader_parameter("shine", shine)
		material.set_shader_parameter("tall", tall)
		_made[key] = material
	return _made[key]
