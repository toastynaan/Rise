class_name DustClouds
extends Node3D
## Clouds of dust from broken stone and hard landings.
##
## Call DustClouds.puff() from anywhere. The first call makes one node with
## a few emitters in the level. They are used in turn, so a burst of
## breaking walls costs no more than `_EMITTERS` clouds.

const _EMITTERS: int = 14
const _GROUP: String = "dust_clouds"

var _clouds: Array[GPUParticles3D] = []
var _next: int = 0


## `size` is about the radius of the cloud in meters.
static func puff(source: Node, position: Vector3, size: float, color: Color = Color(0.5, 0.47, 0.42)) -> void:
	var dust: DustClouds = source.get_tree().get_first_node_in_group(_GROUP) as DustClouds
	if dust == null:
		dust = DustClouds.new()
		Level.of(source).add_child(dust)
	dust._fire(position, size, color)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	for n in _EMITTERS:
		_clouds.append(_make_cloud())


func _fire(position: Vector3, size: float, color: Color) -> void:
	var cloud: GPUParticles3D = _clouds[_next]
	_next = (_next + 1) % _EMITTERS
	var process: ParticleProcessMaterial = cloud.process_material as ParticleProcessMaterial
	process.emission_sphere_radius = size * 0.5
	process.scale_min = size * 0.5
	process.scale_max = size * 1.2
	process.initial_velocity_max = 1.5 + size
	process.color = Color(color, 0.34)
	cloud.global_position = position
	cloud.restart()
	cloud.emitting = true


func _make_cloud() -> GPUParticles3D:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.direction = Vector3.UP
	process.spread = 90.0
	process.initial_velocity_min = 0.5
	process.damping_min = 1.5
	process.damping_max = 3.0
	process.gravity = Vector3(0.0, -0.4, 0.0)
	process.angle_max = 360.0
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp

	var soft: Gradient = Gradient.new()
	soft.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	soft.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = soft
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.95, 0.5)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = texture
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.proximity_fade_enabled = true
	material.proximity_fade_distance = 0.6
	material.roughness = 1.0
	var card: QuadMesh = QuadMesh.new()
	card.material = material

	var cloud: GPUParticles3D = GPUParticles3D.new()
	cloud.process_material = process
	cloud.draw_pass_1 = card
	cloud.amount = 14
	cloud.lifetime = 1.8
	cloud.one_shot = true
	cloud.explosiveness = 0.95
	cloud.emitting = false
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.visibility_aabb = AABB(Vector3.ONE * -9.0, Vector3.ONE * 18.0)
	add_child(cloud)
	return cloud
