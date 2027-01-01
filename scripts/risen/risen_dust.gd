class_name RisenDust
extends Node3D
## Dust under his shoes: a small puff for every step at a run, a bigger one
## for a hard stop or start, and a cloud for a hard landing. Visual only.
##
## A child of RisenBody, named "Dust". Steps use their own few emitters, so
## that they never take one from the walls. See DustClouds.

const _EMITTERS: int = 5
const _RUNNING: float = 5.0
const _COLOR: Color = Color(0.34, 0.29, 0.22, 0.30)
## Falls faster than this raise a cloud.
const _HARD_LANDING: float = 11.0

var _puffs: Array[GPUParticles3D] = []
var _next: int = 0

@onready var _body: RisenBody = get_parent() as RisenBody


func _ready() -> void:
	for n in _EMITTERS:
		_puffs.append(_make_puff())
	_body.feet.stepped.connect(_on_stepped)
	_body.motion.landed.connect(_on_landed)
	_body.motion.jumped.connect(func() -> void: _puff(_body.global_position, 1.2))


func _on_stepped(place: Vector3) -> void:
	if _body.motion.speed > _RUNNING:
		_puff(place, 0.8 + _body.motion.speed * 0.03)


func _on_landed(speed: float) -> void:
	if not _body.is_visible_in_tree():
		return
	_puff(_body.global_position, 1.3)
	if speed > _HARD_LANDING:
		DustClouds.puff(self, _body.global_position + Vector3.UP * 0.1, 0.5 + speed * 0.03, Color(_COLOR, 1.0))


func _puff(place: Vector3, size: float) -> void:
	if not _body.is_visible_in_tree():
		return
	var puff: GPUParticles3D = _puffs[_next]
	_next = (_next + 1) % _EMITTERS
	puff.global_position = place + Vector3.UP * 0.05
	var process: ParticleProcessMaterial = puff.process_material as ParticleProcessMaterial
	process.scale_min = 0.5 * size
	process.scale_max = size
	# Kicked out behind him, against the way he runs.
	process.direction = (Vector3.UP * 0.8 + _body.global_basis.z).normalized()
	puff.restart()


func _make_puff() -> GPUParticles3D:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.06
	process.spread = 38.0
	process.initial_velocity_min = 0.4
	process.initial_velocity_max = 1.5
	process.damping_min = 2.0
	process.damping_max = 4.0
	process.gravity = Vector3(0.0, 0.2, 0.0)
	process.angle_max = 360.0
	process.color = _COLOR
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp

	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.roughness = 1.0
	# A five-sided shape, not a soft ball: the dust of the concept has corners.
	var chunk: CylinderMesh = CylinderMesh.new()
	chunk.top_radius = 0.13
	chunk.bottom_radius = 0.13
	chunk.height = 0.001
	chunk.radial_segments = 5
	chunk.rings = 1
	chunk.material = material

	var puff: GPUParticles3D = GPUParticles3D.new()
	puff.process_material = process
	puff.draw_pass_1 = chunk
	puff.amount = 7
	puff.lifetime = 0.55
	puff.one_shot = true
	puff.explosiveness = 0.92
	puff.emitting = false
	puff.top_level = true
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.visibility_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	add_child(puff)
	return puff
