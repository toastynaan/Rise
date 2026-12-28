class_name BloodBursts
extends Node3D
## Sprays of blood drops in the air. One burst per hit or death.
##
## Add as a child of Gore, named "Bursts".
##
## A fixed set of particle emitters is made once and used in turn. When
## many enemies die at the same moment, the oldest burst is cut short and
## reused.

@export var emitter_count: int = 36
@export var drops_per_burst: int = 38
@export var blood_color: Color = Color(0.42, 0.01, 0.016)

var _emitters: Array[GPUParticles3D] = []
var _next: int = 0


func _ready() -> void:
	var drop: SphereMesh = SphereMesh.new()
	drop.radius = 0.5
	drop.height = 1.0
	drop.radial_segments = 6
	drop.rings = 3
	var drop_material: StandardMaterial3D = StandardMaterial3D.new()
	# Each burst brings its own colour.
	drop_material.vertex_color_use_as_albedo = true
	drop_material.vertex_color_is_srgb = true
	drop_material.roughness = 0.3
	drop.material = drop_material

	for n in emitter_count:
		_emitters.append(_make_emitter(drop))


## Sprays blood from `position` along `direction`. `size` scales the burst.
## `color` is for what does not bleed red. Clear is blood.
func fire(position: Vector3, direction: Vector3, size: float, color: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	var emitter: GPUParticles3D = _emitters[_next]
	_next = (_next + 1) % emitter_count
	var process: ParticleProcessMaterial = emitter.process_material as ParticleProcessMaterial
	var aim: Vector3 = direction.normalized() + Vector3.UP * 0.6
	process.direction = aim.normalized()
	process.color = blood_color
	if color.a > 0.0:
		process.color = color
	process.scale_min = 0.02 * size
	process.scale_max = 0.065 * size
	emitter.global_position = position
	emitter.restart()
	emitter.emitting = true


func _make_emitter(drop: Mesh) -> GPUParticles3D:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.spread = 38.0
	process.initial_velocity_min = 3.0
	process.initial_velocity_max = 8.5
	process.gravity = Vector3(0.0, -20.0, 0.0)

	var emitter: GPUParticles3D = GPUParticles3D.new()
	emitter.process_material = process
	emitter.draw_pass_1 = drop
	emitter.amount = drops_per_burst
	emitter.lifetime = 0.7
	emitter.one_shot = true
	emitter.explosiveness = 0.92
	emitter.emitting = false
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Drops fly well outside the emitter's own small bounding box.
	emitter.visibility_aabb = AABB(Vector3(-8.0, -4.0, -8.0), Vector3(16.0, 12.0, 16.0))
	emitter.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(emitter)
	return emitter
