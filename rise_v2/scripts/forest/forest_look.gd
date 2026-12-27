class_name ForestLook
extends RefCounted
## The shared materials of the forest, each made once.

const _BARK: Shader = preload("res://shaders/bark.gdshader")
const _LEAVES: Shader = preload("res://shaders/leaves.gdshader")
const _ROCK: Shader = preload("res://shaders/rock.gdshader")

static var _made: Dictionary = {}


static func get_bark() -> ShaderMaterial:
	return _make(_BARK)


static func get_leaves() -> ShaderMaterial:
	return _make(_LEAVES)


static func get_rock() -> ShaderMaterial:
	return _make(_ROCK)


static func _make(shader: Shader) -> ShaderMaterial:
	if not _made.has(shader):
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = shader
		_made[shader] = material
	return _made[shader]


## Something that shines in the dark, such as a rune or a key.
static func make_glow(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material
