class_name DustClouds
extends Node3D
## Clouds of dust from broken stone and hard landings.
##
## Call DustClouds.puff() from anywhere. The first call makes one node with
## a few emitters in the level. They are used in turn, so a burst of
## breaking walls costs no more than `_EMITTERS` clouds.

const _EMITTERS: int = 14
const _GROUP: String = "dust_clouds"
## A cloud this near to the player rolls outward as a ring and leaves them free.
const _PLAYER_REACH: float = 1.5
const _PUFF_SHADER: Shader = preload("res://shaders/dust_puff.gdshader")

var _clouds: Array[GPUParticles3D] = []
var _next: int = 0
var _player: Node3D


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
	process.scale_max = size * 1.1
	process.initial_velocity_max = 1.5 + size
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.radial_velocity_min = 0.0
	process.radial_velocity_max = 0.0
	if size >= 0.7 and _is_on_player(position):
		_roll_outward(process, size)
	process.color = color
	cloud.global_position = position
	cloud.restart()
	cloud.emitting = true


func _is_on_player(place: Vector3) -> bool:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player == null:
		return false
	var gap: Vector3 = place - _player.global_position
	return Vector2(gap.x, gap.z).length() < _PLAYER_REACH


func _roll_outward(process: ParticleProcessMaterial, size: float) -> void:
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3.UP
	process.emission_ring_height = 0.1
	process.emission_ring_inner_radius = 0.9 + size * 0.3
	process.emission_ring_radius = 1.2 + size * 0.6
	process.scale_min = size * 0.3
	process.scale_max = size * 0.65
	process.initial_velocity_max = 0.8
	process.radial_velocity_min = 1.5
	process.radial_velocity_max = 2.5 + size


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

	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _PUFF_SHADER
	var card: QuadMesh = QuadMesh.new()
	card.material = material

	var cloud: GPUParticles3D = GPUParticles3D.new()
	cloud.process_material = process
	cloud.draw_pass_1 = card
	cloud.amount = 9
	cloud.lifetime = 1.1
	cloud.one_shot = true
	cloud.explosiveness = 0.95
	cloud.emitting = false
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.visibility_aabb = AABB(Vector3.ONE * -9.0, Vector3.ONE * 18.0)
	add_child(cloud)
	return cloud
