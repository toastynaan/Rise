class_name LeafPuff
extends Node3D
## Leaves that fly up and sail down: from a tree that is felled, or a bush
## that is torn apart.
##
##   LeafPuff.burst(self, place, 2.0)
##
## The first call makes one node with a few emitters in the level. They are
## used in turn, so a falling wood costs no more than _EMITTERS bursts.

const _EMITTERS: int = 10
const _LEAVES: int = 26
const _GROUP: String = "leaf_puffs"
const GREENS: Array[Color] = [Color(0.417, 0.510, 0.230), Color(0.185, 0.329, 0.143)]

var _bursts: Array[GPUParticles3D] = []
var _next: int = 0


## `size` is about the radius of the burst in meters.
static func burst(source: Node, place: Vector3, size: float) -> void:
	var puffs: LeafPuff = source.get_tree().get_first_node_in_group(_GROUP) as LeafPuff
	if puffs == null:
		puffs = LeafPuff.new()
		Level.of(source).add_child(puffs)
	puffs._fire(place, size)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	for n in _EMITTERS:
		_bursts.append(_make_burst())


func _fire(place: Vector3, size: float) -> void:
	var leaves: GPUParticles3D = _bursts[_next]
	_next = (_next + 1) % _EMITTERS
	var motion: ParticleProcessMaterial = leaves.process_material as ParticleProcessMaterial
	motion.emission_sphere_radius = size * 0.6
	motion.initial_velocity_max = 2.5 + size
	leaves.global_position = place
	leaves.restart()
	leaves.emitting = true


func _make_burst() -> GPUParticles3D:
	var motion: ParticleProcessMaterial = ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.direction = Vector3.UP
	motion.spread = 80.0
	motion.initial_velocity_min = 1.0
	motion.gravity = Vector3(0.0, -2.6, 0.0)
	motion.damping_min = 0.8
	motion.damping_max = 1.8
	motion.particle_flag_rotate_y = true
	motion.angle_max = 360.0
	motion.angular_velocity_min = -260.0
	motion.angular_velocity_max = 260.0
	motion.scale_min = 0.7
	motion.scale_max = 1.5
	motion.turbulence_enabled = true
	motion.turbulence_noise_strength = 1.2
	var greens: Gradient = Gradient.new()
	greens.set_color(0, GREENS[0])
	greens.set_color(1, GREENS[1])
	var range_of_greens: GradientTexture1D = GradientTexture1D.new()
	range_of_greens.gradient = greens
	motion.color_initial_ramp = range_of_greens
	var leaves: GPUParticles3D = GPUParticles3D.new()
	leaves.process_material = motion
	leaves.draw_pass_1 = make_leaf()
	leaves.amount = _LEAVES
	leaves.lifetime = 2.2
	leaves.one_shot = true
	leaves.explosiveness = 0.92
	leaves.emitting = false
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaves.visibility_aabb = AABB(Vector3.ONE * -9.0, Vector3.ONE * 18.0)
	add_child(leaves)
	return leaves


static func make_leaf() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for corner: Vector3 in [Vector3(-0.14, 0.0, 0.0), Vector3(0.0, 0.03, 0.07), Vector3(0.16, 0.0, 0.0), Vector3(-0.14, 0.0, 0.0), Vector3(0.16, 0.0, 0.0), Vector3(0.0, 0.03, -0.07)]:
		tool.add_vertex(corner)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	tool.set_material(material)
	return tool.commit()
