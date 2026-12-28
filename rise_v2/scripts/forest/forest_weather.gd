class_name ForestWeather
extends Node
## Puts a ForestMood on the forest: the sky, the mist, the moon and the
## colours of everything that grows.
##
## Add to the floor as a Node named "Weather", before everything that is
## drawn. `mood` is chosen by ForestDeal for each run.
##
## The sky is warm above the way down and cold everywhere else. The mist
## takes its colour from the sky behind it, so far trees do the same. That
## is how the level points the way without a marker.

const _SKY: Shader = preload("res://shaders/forest_sky.gdshader")
## The moon stands ahead of a player who walks towards the way down. Trees
## then turn their dark side to them, and shadows fall their way.
const _MOON_TURN: Vector3 = Vector3(-42.0, 152.0, 0.0)
const _SHADOWS_UNTIL: float = 75.0

@export var mood: ForestMood
@export var way_down: Vector3 = Vector3(0.0, 0.0, -112.0)

var _sky: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	put_on(mood)


func put_on(new_mood: ForestMood) -> void:
	mood = new_mood
	ForestLook.set_mood(mood)
	var moon: DirectionalLight3D = get_parent().get_node("Moon")
	_set_moon(moon)
	_set_sky(-moon.basis.z)
	var landmark: ForestLandmark = get_parent().get_node_or_null("Landmark") as ForestLandmark
	if landmark != null:
		landmark.set_mood(mood)
	_set_air((get_parent().get_node("WorldEnvironment") as WorldEnvironment).environment)


func _set_moon(moon: DirectionalLight3D) -> void:
	moon.rotation_degrees = _MOON_TURN
	moon.light_color = mood.moon_color
	moon.light_energy = mood.moon_energy
	moon.light_angular_distance = 0.0
	moon.shadow_blur = 0.6
	moon.directional_shadow_max_distance = _SHADOWS_UNTIL


func _set_sky(moon_shines: Vector3) -> void:
	_sky.shader = _SKY
	_sky.set_shader_parameter("high_color", mood.high_color)
	_sky.set_shader_parameter("mist_color", mood.mist_color)
	_sky.set_shader_parameter("far_color", mood.far_color)
	_sky.set_shader_parameter("warm_color", mood.warm_color)
	_sky.set_shader_parameter("moon_color", mood.moon_color)
	_sky.set_shader_parameter("moon_way", -moon_shines)
	_sky.set_shader_parameter("way_down", way_down)


func _set_air(air: Environment) -> void:
	var sky: Sky = Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	air.sky = sky
	air.background_mode = Environment.BG_SKY
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = mood.ambient_color
	air.ambient_light_energy = mood.ambient_energy
	air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	air.fog_mode = Environment.FOG_MODE_DEPTH
	air.fog_density = 1.0
	air.fog_depth_begin = mood.mist_begins
	air.fog_depth_end = mood.mist_ends
	air.fog_depth_curve = 1.0
	air.fog_light_color = mood.mist_color.darkened(0.12)
	air.fog_aerial_perspective = 0.45
	air.fog_sky_affect = 0.0
	air.ssao_intensity = 1.2
	air.adjustment_contrast = 1.04
	air.adjustment_saturation = 1.08
