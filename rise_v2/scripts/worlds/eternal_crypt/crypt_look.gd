class_name CryptLook
extends RefCounted
## The materials of the Eternal Crypt, each made once: moon-grey stone, dark
## stone, bone, bronze, iron, wax, gold, and the two lights, candle flames and
## souls.
##
## The enemies are pale, so the ground is darker than they are, and what
## stands on it is lighter than the ground.

## Green light means necromancy: here the dead get up again.
const SOUL: Color = Color(0.36, 1.0, 0.52)
## Candle light means: this way.
const CANDLE: Color = Color(1.0, 0.70, 0.30)
## The fire of the next world, behind the vault door.
const FIRE: Color = Color(1.0, 0.42, 0.13)
const DUST: Color = Color(0.46, 0.46, 0.44)
const BONE_DUST: Color = Color(0.66, 0.62, 0.52)

const _STONE: Color = Color(0.50, 0.51, 0.52)
const _PALE: Color = Color(0.60, 0.60, 0.57)
## The city walls are darker and plainer, so that they stay behind.
const _WALL: Color = Color(0.33, 0.335, 0.34)
const _DARK: Color = Color(0.21, 0.205, 0.215)
const _BONE: Color = Color(0.72, 0.67, 0.54)
const _BRONZE: Color = Color(0.36, 0.25, 0.14)
const _IRON: Color = Color(0.13, 0.125, 0.14)
const _WAX: Color = Color(0.86, 0.76, 0.56)
const _SOIL: Color = Color(0.17, 0.145, 0.125)
const _FLAME: Shader = preload("res://shaders/eternal_crypt_flame.gdshader")

static var _made: Dictionary = {}


## Laid stones that nothing breaks.
static func get_stone() -> ShaderMaterial:
	return WorldLook.make_stone(_STONE, 0.0, 1.0, 0.25)


## The same with the dark cracks that mean "this can break".
static func get_weak_stone() -> ShaderMaterial:
	return WorldLook.make_stone(_STONE, 0.65, 1.0, 0.25)


## Smooth carved stone, for statues, graves and sarcophagi. It can break.
static func get_carved() -> ShaderMaterial:
	return WorldLook.make_stone(_PALE, 0.36, 0.0, 0.35)


## For roofs and ribs that could stand between the camera and the player.
static func get_roof() -> ShaderMaterial:
	return WorldLook.make_stone(_DARK.lightened(0.10), 0.55, 0.6, 0.3, true)


static func get_wall() -> ShaderMaterial:
	return WorldLook.make_stone(_WALL, 0.0, 0.3, 0.0)


static func get_dark() -> ShaderMaterial:
	return WorldLook.make_stone(_DARK, 0.0, 0.8, 0.0)


static func get_bone() -> ShaderMaterial:
	return WorldLook.make_stone(_BONE, 0.0, 0.0, 0.0)


static func get_bronze() -> ShaderMaterial:
	return WorldLook.make_stone(_BRONZE, 0.0, 0.0, 0.18)


static func get_iron() -> ShaderMaterial:
	return WorldLook.make_stone(_IRON, 0.0, 0.0, 0.0, true)


static func get_wax() -> ShaderMaterial:
	return WorldLook.make_stone(_WAX, 0.0, 0.0, 0.0, true)


static func get_soil() -> ShaderMaterial:
	return WorldLook.make_stone(_SOIL, 0.0, 0.0, 0.3)


static func get_gold() -> StandardMaterial3D:
	return _find(&"gold", func() -> Material: return WorldLook.make_glow(Color(1.0, 0.68, 0.22), 0.55)) as StandardMaterial3D


static func get_soul() -> StandardMaterial3D:
	return _find(&"soul", func() -> Material: return WorldLook.make_glow(SOUL, 2.6)) as StandardMaterial3D


## A flame that dances. Many of them can share one draw call.
static func get_flame() -> ShaderMaterial:
	return _find(&"flame", func() -> Material: return _make_flame(CANDLE)) as ShaderMaterial


static func get_soul_flame() -> ShaderMaterial:
	return _find(&"soul_flame", func() -> Material: return _make_flame(SOUL)) as ShaderMaterial


static func _make_flame(color: Color) -> Material:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _FLAME
	material.set_shader_parameter("flame_color", color)
	return material


static func _find(key: StringName, make: Callable) -> Material:
	if not _made.has(key):
		_made[key] = make.call()
	return _made[key]
