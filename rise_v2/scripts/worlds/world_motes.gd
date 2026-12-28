class_name WorldMotes
extends Node3D
## Small things in the air around the camera: dust, embers, spores, ash,
## stars. They move along with the camera, so a few are enough.
##
##   world.add(WorldMotes.make(Color(1.0, 0.5, 0.2), 60, Vector3(0, 1.2, 0)), "Embers")

var _swarm: GPUParticles3D


## `drift` is the way they go, in m/s. `shine` above 1 makes them glow.
static func make(color: Color, count: int, drift: Vector3 = Vector3.ZERO, size: float = 0.05, shine: float = 1.8, wander: float = 0.6) -> WorldMotes:
	var motes: WorldMotes = WorldMotes.new()
	var dot: SphereMesh = SphereMesh.new()
	dot.radius = size * 0.5
	dot.height = size
	dot.radial_segments = 4
	dot.rings = 2
	dot.material = ForestLook.make_glow(color, shine)
	var motion: ParticleProcessMaterial = ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(22.0, 5.0, 22.0)
	motion.gravity = Vector3.ZERO
	motion.direction = drift.normalized()
	motion.spread = 25.0
	motion.initial_velocity_min = drift.length() * 0.5
	motion.initial_velocity_max = drift.length() * 1.3
	motion.turbulence_enabled = true
	motion.turbulence_noise_strength = wander
	motion.scale_min = 0.5
	motion.scale_max = 1.6
	var swarm: GPUParticles3D = GPUParticles3D.new()
	swarm.amount = count
	swarm.lifetime = 6.0
	swarm.preprocess = 5.0
	swarm.process_material = motion
	swarm.draw_pass_1 = dot
	swarm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	swarm.visibility_aabb = AABB(Vector3(-40.0, -20.0, -40.0), Vector3(80.0, 40.0, 80.0))
	motes._swarm = swarm
	motes.add_child(swarm)
	return motes


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		_swarm.global_position = camera.global_position - camera.global_basis.z * 9.0
