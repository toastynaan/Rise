class_name EmberLook
extends RefCounted
## The materials only the Ember Realm has. Everything else is
## painted by the WorldMood.
##
## Three kinds of ground must never be mixed up: safe ground is violet-grey,
## thin crust is black with glowing cracks, and lava is bright orange.

const EMBER: Color = Color(1.0, 0.42, 0.11)
const COLD: Color = Color(0.72, 0.68, 1.0)
const FORT_STONE: Color = Color(0.255, 0.215, 0.300)
const CRYPT_STONE: Color = Color(0.430, 0.440, 0.510)
const CHARRED: Color = Color(0.170, 0.120, 0.145)
const IRON: Color = Color(0.330, 0.310, 0.400)
const ASH_DUST: Color = Color(0.42, 0.36, 0.44)
const SOOT: Color = Color(0.24, 0.19, 0.25)
## Where the lava stands when the tide is out.
const LAVA_LEVEL: float = -0.35
const _FALL: Shader = preload("res://shaders/ember_fall.gdshader")
const _BANK: Shader = preload("res://shaders/ember_bank.gdshader")
const _CRUST: Shader = preload("res://shaders/ember_crust.gdshader")
const _LIQUID: Shader = preload("res://shaders/world_liquid.gdshader")

static var _made: Dictionary = {}


## The burnt walls of the fortresses. Their cracks glow, and mean the same as
## everywhere: this can break.
static func get_fort_stone() -> ShaderMaterial:
	var material: ShaderMaterial = WorldLook.make_stone(FORT_STONE, 0.62, 1.0)
	material.set_shader_parameter("crack_color", Color(0.82, 0.27, 0.08))
	material.set_shader_parameter("dark_color", Color(0.115, 0.085, 0.140))
	return material


static func get_wood() -> ShaderMaterial:
	return ForestLook.get_flat(CHARRED)


static func get_iron() -> ShaderMaterial:
	return ForestLook.get_flat(IRON)


## Volcanic glass: nearly black, and pale where it looks up.
static func get_obsidian() -> ShaderMaterial:
	if not _made.has(&"obsidian"):
		var glass: ShaderMaterial = ForestLook.get_flat(Color(0.47, 0.34, 0.60))
		glass.set_shader_parameter("dark_color", Color(0.075, 0.045, 0.125))
		_made[&"obsidian"] = glass
	return _made[&"obsidian"]


static func get_coals() -> StandardMaterial3D:
	if not _made.has(&"coals"):
		_made[&"coals"] = WorldLook.make_glow(EMBER, 1.9)
	return _made[&"coals"]


static func get_bank() -> ShaderMaterial:
	return _fetch(&"bank", _BANK, {"lava_level": LAVA_LEVEL})


static func get_crust() -> ShaderMaterial:
	return _fetch(&"crust", _CRUST, {})


## Slabs of laid stone that are about to give way: paler, with thin cracks.
static func get_loose_slab() -> ShaderMaterial:
	return _fetch(&"slab", _CRUST, {"plate_color": Color(0.300, 0.255, 0.350), "edge_color": Color(0.355, 0.305, 0.410), "cracks": 0.016, "grain": 0.8})


static func get_fall() -> ShaderMaterial:
	return _fetch(&"fall", _FALL, {})


## A geyser runs up, and quickly.
static func get_spout() -> ShaderMaterial:
	return _fetch(&"spout", _FALL, {"speed": -1.7, "streaks": 5.0, "ragged": 0.0, "energy": 1.3})


## The liquid itself. WorldHazard and every place the tide floods share these
## numbers, so that lava looks the same everywhere.
static func paint_lava(material: ShaderMaterial) -> void:
	material.shader = _LIQUID
	for value: Array in [["deep_color", Color(0.66, 0.10, 0.03)], ["shallow_color", Color(0.98, 0.31, 0.05)], ["gleam_color", Color(1.0, 0.74, 0.28)],
			["crust_color", Color(0.17, 0.065, 0.075)], ["shine", 0.72], ["crust", 0.50], ["flow", Vector2(0.050, 0.022)], ["sway", 0.06]]:
		material.set_shader_parameter(value[0], value[1])


static func make_lava() -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	paint_lava(material)
	return material


static func _fetch(key: StringName, shader: Shader, values: Dictionary) -> ShaderMaterial:
	if not _made.has(key):
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = shader
		for value: String in values:
			material.set_shader_parameter(value, values[value])
		_made[key] = material
	return _made[key]
