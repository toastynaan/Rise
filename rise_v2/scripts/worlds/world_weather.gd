class_name WorldWeather
extends Node
## Puts a WorldMood on a world: sky, haze, light and the colours of every
## shared material. When the floor collapses it fades to the mood's doom.
##
## Made by WorldFloor as the node "Weather", before everything that is drawn.
## The haze takes its colour from the sky behind it, which is warm above the
## way down. That is how a level points the way without a marker.

const _SKY: Shader = preload("res://shaders/world_sky.gdshader")
const _SHADOWS_UNTIL: float = 80.0
const _DOOM_SECONDS: float = 3.5

@export var mood: WorldMood
@export var way_down: Vector3 = Vector3(0.0, 0.0, -100.0)

var sky: ShaderMaterial = ShaderMaterial.new()

var _sun: DirectionalLight3D
var _world: WorldEnvironment


func _ready() -> void:
	_sun = get_parent().get_node("Moon")
	_world = get_parent().get_node("WorldEnvironment")
	put_on(mood)
	_connect.call_deferred()


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(&"body_day", 0.0)


func put_on(new_mood: WorldMood) -> void:
	mood = new_mood
	WorldLook.set_mood(mood)
	RenderingServer.global_shader_parameter_set(&"body_day", mood.body_day)
	_world.set("breach_ambient", mood.doom_ambient)
	_set_sun()
	_set_sky()
	_set_air(_world.environment)


func _connect() -> void:
	var run: RunDirector = RunDirector.find(self)
	if run != null:
		run.phase_changed.connect(_on_phase_changed)


func _on_phase_changed(phase: RunDirector.Phase) -> void:
	if phase != RunDirector.Phase.BREACH:
		return
	var tween: Tween = create_tween().set_parallel()
	tween.tween_method(func(share: float) -> void: sky.set_shader_parameter("doom", share), 0.0, 1.0, _DOOM_SECONDS)
	tween.tween_property(_sun, "light_color", mood.doom_sun, _DOOM_SECONDS)
	tween.tween_method(func(haze: Color) -> void: _world.environment.fog_light_color = haze, mood.mist_color, mood.doom_haze, _DOOM_SECONDS)


func _set_sun() -> void:
	_sun.rotation_degrees = Vector3(-mood.sun_height, mood.sun_turn, 0.0)
	_sun.light_color = mood.sun_color
	_sun.light_energy = mood.sun_energy
	_sun.light_angular_distance = 0.0
	_sun.shadow_enabled = true
	_sun.shadow_blur = 0.7
	_sun.directional_shadow_max_distance = _SHADOWS_UNTIL


func _set_sky() -> void:
	sky.shader = _SKY
	if mood.sky != null:
		sky.shader = mood.sky
	var values: Dictionary = {
		"high_color": mood.high_color, "mist_color": mood.mist_color, "far_color": mood.far_color, "warm_color": mood.warm_color,
		"ridge_color": mood.ridge_color, "ridge_height": mood.ridge_height, "ridge_sharpness": mood.ridge_sharpness,
		"cloud_color": mood.cloud_color, "clouds": mood.clouds, "stars": mood.stars,
		"sun_color": mood.sun_color, "sun_way": _sun.basis.z, "way_down": way_down, "doom": 0.0}
	for parameter: String in values:
		sky.set_shader_parameter(parameter, values[parameter])


func _set_air(air: Environment) -> void:
	var far: Sky = Sky.new()
	far.sky_material = sky
	far.radiance_size = Sky.RADIANCE_SIZE_256
	far.process_mode = Sky.PROCESS_MODE_REALTIME
	air.sky = far
	air.background_mode = Environment.BG_SKY
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = mood.ambient_color
	air.ambient_light_energy = mood.ambient_energy
	air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_exposure = mood.exposure
	air.tonemap_white = 2.6
	air.glow_enabled = true
	air.glow_intensity = mood.glow
	air.glow_hdr_threshold = 1.05
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_DEPTH
	air.fog_density = 1.0
	air.fog_depth_begin = mood.mist_begins
	air.fog_depth_end = mood.mist_ends
	air.fog_depth_curve = 0.9
	air.fog_light_color = mood.mist_color
	air.fog_aerial_perspective = 0.6
	air.fog_sky_affect = 0.0
	air.ssao_enabled = true
	air.ssao_radius = 1.4
	air.ssao_intensity = 1.3
	air.adjustment_enabled = true
	air.adjustment_contrast = 1.05
	air.adjustment_saturation = mood.saturation
