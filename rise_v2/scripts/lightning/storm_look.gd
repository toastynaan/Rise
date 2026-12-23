class_name StormLook
extends Node3D
## The cloud, its shadow and the rain of a storm. Used by StormCloud and Thunderhead.
## It hangs high, and thins out near the camera. Visual only.

const _SHADER: Shader = preload("res://shaders/storm_cloud.gdshader")
const _HEIGHT: float = 7.6
const _LAYERS: int = 3
const _GROW_TIME: float = 0.35
const _LINGER: float = 0.8

var radius: float = 6.0
var is_raining: bool = false
## 0 to 1. How near the great bolt is.
var darkness: float = 0.0

var _materials: Array[ShaderMaterial] = []
var _strength: float = 0.0
var _goal: float = 1.0
var _rain: GPUParticles3D


func _ready() -> void:
	for n in _LAYERS:
		_add_layer(n, _HEIGHT + 0.7 * n, false)
	_add_layer(_LAYERS, 0.05, true)
	if is_raining:
		_add_rain()


func _process(delta: float) -> void:
	_strength = move_toward(_strength, _goal, delta / _GROW_TIME)
	for material in _materials:
		material.set_shader_parameter("strength", _strength)
		material.set_shader_parameter("darkness", darkness)


## Lets the cloud thin out and the last rain fall after the storm is gone.
func leave_behind() -> void:
	reparent(Level.of(self))
	_goal = 0.0
	if _rain != null:
		_rain.emitting = false
	create_tween().tween_callback(queue_free).set_delay(_LINGER)


func _add_layer(number: int, height: float, is_shadow: bool) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * radius * (2.3 - 0.1 * number)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SHADER
	material.set_shader_parameter("layer", float(number))
	material.set_shader_parameter("is_shadow", is_shadow)
	_materials.append(material)
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = plane
	visual.material_override = material
	visual.position.y = height
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)


func _add_rain() -> void:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3.UP
	process.emission_ring_height = 1.0
	process.emission_ring_inner_radius = 0.0
	process.emission_ring_radius = radius
	process.direction = Vector3.DOWN
	process.spread = 2.0
	process.initial_velocity_min = 16.0
	process.initial_velocity_max = 20.0
	process.gravity = Vector3.ZERO
	var drop: BoxMesh = BoxMesh.new()
	drop.size = Vector3(0.014, 0.42, 0.014)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.62, 0.7, 0.85, 0.3)
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 2.0
	material.distance_fade_max_distance = 6.0
	drop.material = material
	_rain = GPUParticles3D.new()
	_rain.process_material = process
	_rain.draw_pass_1 = drop
	_rain.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	_rain.amount = 220
	_rain.lifetime = 0.5
	_rain.position.y = _HEIGHT - 0.5
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.visibility_aabb = AABB(Vector3(-14.0, -11.0, -14.0), Vector3(28.0, 13.0, 28.0))
	add_child(_rain)
