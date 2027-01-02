class_name FlameTone
extends RefCounted
## The four colours of a fire, from its heart to its tips.
##
##   FlameTone.fire()          the fire of the school, as flame.gdshaderinc has it
##   FlameTone.of(player)      the fire this player burns with: another one when
##                             a Fusion has changed it
##   tone.give(material)       paints a shader that uses flame.gdshaderinc
##
## The colours of plain Fire are read out of the shader and are not written down
## here. Change them in schools/fire/shared/flame.gdshaderinc, and everything that
## asks for a tone follows.

const _NAMES: Array[StringName] = [&"core_color", &"hot_color", &"warm_color", &"tip_color"]
const _SHADER: Shader = preload("res://schools/fire/shared/flame_batch.gdshader")
## The Fusions that burn in a colour of their own: core, middle and deep. The one
## the player got last counts.
const _FUSIONS: Dictionary[StringName, Array] = {
	&"hellfire": [HellfireLook.CORE, HellfireLook.MID, HellfireLook.DEEP],
	&"soulflame": [BlueFire.CORE, BlueFire.MID, BlueFire.DEEP],
	&"divine_flame": [FireLook.HOLY_CORE, FireLook.HOLY_MID, FireLook.HOLY_DEEP],
}

static var _fire: FlameTone

var core: Color
var hot: Color
var warm: Color
var tip: Color


func _init(new_core: Color, new_hot: Color, new_warm: Color, new_tip: Color) -> void:
	core = new_core
	hot = new_hot
	warm = new_warm
	tip = new_tip


static func fire() -> FlameTone:
	if _fire == null:
		var colors: Array[Color] = []
		for uniform_name in _NAMES:
			colors.append(_read(uniform_name))
		_fire = FlameTone.new(colors[0], colors[1], colors[2], colors[3])
	return _fire


static func of(player: PlayerController) -> FlameTone:
	if player == null:
		return fire()
	var held: Array[StringName] = player.fusions.get_held()
	for n in range(held.size() - 1, -1, -1):
		if _FUSIONS.has(held[n]):
			var colors: Array = _FUSIONS[held[n]]
			return FlameTone.new(colors[0], (colors[1] as Color).lerp(colors[0], 0.4), colors[1], colors[2])
	return fire()


func give(material: ShaderMaterial) -> void:
	var colors: Array[Color] = [core, hot, warm, tip]
	for n in _NAMES.size():
		material.set_shader_parameter(_NAMES[n], colors[n])


## The colour a share of the way from this tone to another.
func toward(other: FlameTone, share: float) -> FlameTone:
	return FlameTone.new(core.lerp(other.core, share), hot.lerp(other.hot, share), warm.lerp(other.warm, share), tip.lerp(other.tip, share))


static func _read(uniform_name: StringName) -> Color:
	var value: Variant = RenderingServer.shader_get_parameter_default(_SHADER.get_rid(), uniform_name)
	if value is Color:
		return value
	if value is Vector3:
		return Color(value.x, value.y, value.z)
	# Without a screen there are no shaders to ask.
	return Schools.color_of(Schools.School.FIRE)
