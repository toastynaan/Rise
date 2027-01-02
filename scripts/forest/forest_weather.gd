class_name ForestWeather
extends Node
## Puts a ForestMood on the forest: the sky, the haze, the sun and the
## colours of everything that grows.
##
## Add to the floor as a Node named "Weather", before everything that is
## drawn. `mood` is chosen by ForestDeal for each run.
##
## The sky is clear and warm above the way down, and the gold in the great
## ring stands in front of it. The haze takes its colour from the sky behind
## it, so far trees do the same. That is how the level points the way without
## a marker.
##
## When the floor collapses, the day ends: the sky turns red, the sun goes
## down to an ember, and what it does not reach is dusk. The ground must not
## turn red itself, or nobody could see blood and enemies on it.

const _SKY: Shader = preload("res://shaders/forest_sky.gdshader")
const _SHADOWS_UNTIL: float = 85.0
const _DOOM_SECONDS: float = 3.5
const _DOOM_SUN: Color = Color(1.0, 0.56, 0.34)
## For breach_mood.gd, which fades the light from all around.
const _DOOM_AMBIENT: Color = Color(0.52, 0.34, 0.42)
const _DOOM_HAZE: Color = Color(0.30, 0.05, 0.06)

@export var mood: ForestMood
@export var way_down: Vector3 = Vector3(0.0, 0.0, -112.0)

var _sky: ShaderMaterial = ShaderMaterial.new()
var _sun: DirectionalLight3D
var _world: WorldEnvironment


func _ready() -> void:
	# Every level names its main light "Moon".
	_sun = get_parent().get_node("Moon")
	_world = get_parent().get_node("WorldEnvironment")
	_world.set("breach_ambient", _DOOM_AMBIENT)
	put_on(mood)
	# Enemies are painted for the dark floors. See body.gdshaderinc.
	RenderingServer.global_shader_parameter_set(&"body_day", 1.0)
	_connect.call_deferred()


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(&"body_day", 0.0)


func put_on(new_mood: ForestMood) -> void:
	mood = new_mood
	ForestLook.set_mood(mood)
	_set_sun()
	_set_sky(_sun.basis.z)
	var landmark: ForestLandmark = get_parent().get_node_or_null("Landmark") as ForestLandmark
	if landmark != null:
		landmark.set_mood(mood, _sun.basis.z)
	_set_air(_world.environment)


func _connect() -> void:
	var run: RunDirector = RunDirector.find(self)
	if run != null:
		run.phase_changed.connect(_on_phase_changed)


func _on_phase_changed(phase: RunDirector.Phase) -> void:
	if phase != RunDirector.Phase.BREACH:
		return
	var tween: Tween = create_tween().set_parallel()
	tween.tween_method(func(share: float) -> void: _sky.set_shader_parameter("doom", share), 0.0, 1.0, _DOOM_SECONDS)
	tween.tween_property(_sun, "light_color", _DOOM_SUN, _DOOM_SECONDS)
	tween.tween_property(_sun, "light_energy", mood.sun_energy * 0.6, _DOOM_SECONDS)
	tween.tween_method(func(haze: Color) -> void: _world.environment.fog_light_color = haze, mood.mist_color, _DOOM_HAZE, _DOOM_SECONDS)


func _set_sun() -> void:
	_sun.rotation_degrees = Vector3(-mood.sun_height, mood.sun_turn, 0.0)
	_sun.light_color = mood.sun_color
	_sun.light_energy = mood.sun_energy
	_sun.light_angular_distance = 0.0
	_sun.shadow_blur = 0.6
	_sun.directional_shadow_max_distance = _SHADOWS_UNTIL


func _set_sky(sun_way: Vector3) -> void:
	_sky.shader = _SKY
	var colors: Dictionary = {
		"high_color": mood.high_color, "low_color": mood.low_color, "cloud_color": mood.cloud_color, "cloud_shade": mood.cloud_shade,
		"cloud_share": mood.cloud_share, "mist_color": mood.mist_color, "far_color": mood.far_color, "warm_color": mood.warm_color,
		"tree_color": mood.leaf_mid, "sun_color": mood.sun_color, "sun_way": sun_way, "way_down": way_down, "doom": 0.0}
	for parameter: String in colors:
		_sky.set_shader_parameter(parameter, colors[parameter])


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
	# The night levels need a strong lift. By day it would bleach the greens.
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_exposure = 1.0
	air.tonemap_white = 2.6
	air.glow_intensity = 0.25
	air.fog_mode = Environment.FOG_MODE_DEPTH
	air.fog_density = 1.0
	air.fog_depth_begin = mood.mist_begins
	air.fog_depth_end = mood.mist_ends
	air.fog_depth_curve = 0.75
	air.fog_light_color = mood.mist_color
	air.fog_aerial_perspective = 0.6
	air.fog_sky_affect = 0.0
	air.ssao_intensity = 1.3
	air.adjustment_contrast = 1.04
	air.adjustment_saturation = 1.0
