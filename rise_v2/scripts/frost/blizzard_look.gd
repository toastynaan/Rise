class_name BlizzardLook
extends Node3D
## The falling snow, driving ice and low mist of a BlizzardStorm. Thinner
## close to the camera, so it never hides the crowd. Visual only.

const _LINGER: float = 1.2
const _TOP: float = 6.0

const _RED: Color = Color(0.95, 0.12, 0.14, 0.9)

## Red snow. Set it before it is added.
var is_red: bool = false

var _snow: GPUParticles3D
var _ice: GPUParticles3D
var _wide: GPUParticles3D
var _light: OmniLight3D


func _ready() -> void:
	_snow = _make(260, 1.3, FrostLook.make_flake(0.09, 0.8), Vector3(3.0, -5.0, 1.5), 0.6)
	var splinter: PrismMesh = PrismMesh.new()
	splinter.size = Vector3(0.05, 0.55, 0.05)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.68, 0.88, 0.98)
	material.roughness = 0.15
	material.emission_enabled = true
	material.emission = Color(0.3, 0.6, 0.85)
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	material.distance_fade_min_distance = 3.0
	material.distance_fade_max_distance = 8.0
	splinter.material = material
	if is_red:
		material.albedo_color = _RED
		material.emission = Color(0.4, 0.02, 0.03)
		((_snow.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_color = _RED
	_ice = _make(70, 0.45, splinter, Vector3(0.0, -15.0, 0.0), 0.0)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.55, 0.8, 1.0)
	_light.light_energy = 0.5
	_light.position.y = 3.0
	add_child(_light)


func set_storm(radius: float, is_closed: bool, winter: float, player_place: Vector3) -> void:
	(_snow.process_material as ParticleProcessMaterial).emission_ring_radius = radius
	(_ice.process_material as ParticleProcessMaterial).emission_ring_radius = radius * 0.9
	_light.omni_range = radius * 2.0
	_ice.speed_scale = 1.6 if is_closed else 1.0
	if winter <= 0.0:
		return
	if _wide == null:
		_wide = _make(520, 1.8, FrostLook.make_flake(0.065, 0.7), Vector3(2.0, -3.6, 1.0), 0.5)
		_wide.top_level = true
		(_wide.process_material as ParticleProcessMaterial).emission_ring_radius = winter
	_wide.global_position = player_place + Vector3.UP * _TOP


## Lets the last flakes fall after the storm is gone.
func leave_behind() -> void:
	var place: Transform3D = global_transform
	var level: Node = Level.of(self)
	get_parent().remove_child(self)
	level.add_child(self)
	global_transform = place
	for emitter: GPUParticles3D in [_snow, _ice, _wide]:
		if emitter != null:
			emitter.emitting = false
	var tween: Tween = create_tween()
	tween.tween_property(_light, "light_energy", 0.0, 0.5)
	tween.tween_interval(_LINGER)
	tween.tween_callback(queue_free)


func _make(amount: int, lifetime: float, mesh: Mesh, velocity: Vector3, turbulence: float) -> GPUParticles3D:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3.UP
	process.emission_ring_height = 1.0
	process.emission_ring_inner_radius = 0.0
	process.emission_ring_radius = 3.5
	process.direction = velocity.normalized()
	process.spread = 8.0
	process.initial_velocity_min = velocity.length() * 0.8
	process.initial_velocity_max = velocity.length() * 1.2
	process.gravity = Vector3.ZERO
	process.scale_min = 0.5
	process.scale_max = 1.2
	if turbulence > 0.0:
		process.turbulence_enabled = true
		process.turbulence_noise_strength = turbulence
		process.turbulence_noise_scale = 3.0
	var emitter: GPUParticles3D = GPUParticles3D.new()
	emitter.process_material = process
	emitter.draw_pass_1 = mesh
	emitter.amount = amount
	emitter.lifetime = lifetime
	emitter.position.y = _TOP
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.visibility_aabb = AABB(Vector3(-20.0, -8.0, -20.0), Vector3(40.0, 10.0, 40.0))
	add_child(emitter)
	return emitter
