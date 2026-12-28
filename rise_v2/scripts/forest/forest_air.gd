class_name ForestAir
extends Node3D
## The small things in the air around the player: gold motes in the sunlight,
## leaves that sail down, and a few butterflies. All of them move along with
## the camera. What grows on the ground is in ForestGrowth.

const _MOTES: int = 46
const _LEAVES: int = 16
const _BUTTERFLIES: int = 12

@export var ground: GroundHeights

var _flying: Array[GPUParticles3D] = []


func _ready() -> void:
	_add_motes()
	_add_leaves()
	_add_butterflies()


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var place: Vector3 = ground.put(camera.global_position - camera.global_basis.z * 8.0)
	for swarm in _flying:
		swarm.global_position = place + Vector3.UP * 1.6


func _add_motes() -> void:
	var dot: SphereMesh = SphereMesh.new()
	dot.radius = 0.028
	dot.height = 0.056
	dot.radial_segments = 4
	dot.rings = 2
	dot.material = ForestLook.make_glow(ForestLook.GOLD, 1.6)
	_add_swarm(dot, _MOTES, 0.5, 0.6)


## They start high up in the crowns.
func _add_leaves() -> void:
	var swarm: GPUParticles3D = _add_swarm(LeafPuff.make_leaf(), _LEAVES, 0.5, 0.9)
	var motion: ParticleProcessMaterial = swarm.process_material
	motion.emission_shape_offset = Vector3.UP * 6.0
	motion.gravity = Vector3(0.12, -0.16, 0.05)
	motion.particle_flag_rotate_y = true
	motion.angular_velocity_min = -90.0
	motion.angular_velocity_max = 90.0
	motion.color = LeafPuff.GREENS[0]


func _add_butterflies() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		for corner: Vector3 in [Vector3(0, 0, 0.05), Vector3(0.17 * side, 0, 0.12), Vector3(0.10 * side, 0, -0.03), Vector3(0, 0, 0.0), Vector3(0.10 * side, 0, -0.03), Vector3(0.09 * side, 0, -0.13)]:
			tool.add_vertex(corner)
	var wings: ArrayMesh = tool.commit()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/butterfly.gdshader")
	wings.surface_set_material(0, material)
	_add_swarm(wings, _BUTTERFLIES, 1.4, 1.6)


func _add_swarm(shape: Mesh, count: int, speed: float, drift: float) -> GPUParticles3D:
	var motion: ParticleProcessMaterial = ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(24.0, 1.4, 24.0)
	motion.gravity = Vector3.ZERO
	motion.initial_velocity_min = speed * 0.2
	motion.initial_velocity_max = speed
	motion.spread = 180.0
	motion.turbulence_enabled = true
	motion.turbulence_noise_strength = drift
	var swarm: GPUParticles3D = GPUParticles3D.new()
	swarm.amount = count
	swarm.lifetime = 7.0
	swarm.preprocess = 6.0
	swarm.process_material = motion
	swarm.draw_pass_1 = shape
	swarm.visibility_aabb = AABB(Vector3(-30.0, -6.0, -30.0), Vector3(60.0, 18.0, 60.0))
	add_child(swarm)
	_flying.append(swarm)
	return swarm
