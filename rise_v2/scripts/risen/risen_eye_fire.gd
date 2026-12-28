class_name RisenEyeFire
extends Node3D
## Sparks that trail from the eyes, and the light they throw on his face.
## Both grow with his power, so a strong Risen leaves a line of fire behind
## him when he runs. Visual only.
##
## A child of the Risen's head, named "EyeFire".

## The middle of each eye, from the head bone.
const _EYES: Array[Vector3] = [Vector3(0.050, 0.082, 0.098), Vector3(-0.050, 0.082, 0.098)]
const _MOST_SPARKS: int = 22
const _LIGHT_ENERGY: float = 0.6
const _FIRE: Color = Color(1.0, 0.42, 0.10)

var _sparks: Array[GPUParticles3D] = []
var _light: OmniLight3D = OmniLight3D.new()

@onready var _body: RisenBody = RisenBody.of(self)


func _ready() -> void:
	for place in _EYES:
		var spark: GPUParticles3D = _make_sparks()
		spark.position = place
		add_child(spark)
		_sparks.append(spark)
	_light.light_color = _FIRE
	_light.omni_range = 0.9
	_light.omni_attenuation = 1.6
	_light.position = Vector3(0.0, 0.05, 0.26)
	add_child(_light)


func _process(_delta: float) -> void:
	var glow: float = _body.look.get_glow()
	_light.light_energy = glow * _LIGHT_ENERGY
	for spark in _sparks:
		spark.amount_ratio = clampf(glow * 1.1, 0.0, 1.0)
		spark.emitting = glow > 0.05 and _body.is_visible_in_tree()


func _make_sparks() -> GPUParticles3D:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.012
	process.direction = Vector3.UP
	process.spread = 35.0
	process.initial_velocity_min = 0.05
	process.initial_velocity_max = 0.25
	process.gravity = Vector3(0.0, 0.5, 0.0)
	process.scale_min = 0.45
	process.scale_max = 1.0
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	var shrink_texture: CurveTexture = CurveTexture.new()
	shrink_texture.curve = shrink
	process.scale_curve = shrink_texture
	var cool: Gradient = Gradient.new()
	cool.set_color(0, Color(3.2, 1.7, 0.5, 1.0))
	cool.set_color(1, Color(1.4, 0.16, 0.02, 0.0))
	var cool_texture: GradientTexture1D = GradientTexture1D.new()
	cool_texture.gradient = cool
	cool_texture.use_hdr = true
	process.color_ramp = cool_texture

	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# A slim diamond, in the flat style of the rest of him.
	var shard: PrismMesh = PrismMesh.new()
	shard.size = Vector3(0.011, 0.026, 0.001)
	shard.material = material

	var spark: GPUParticles3D = GPUParticles3D.new()
	spark.process_material = process
	spark.draw_pass_1 = shard
	spark.amount = _MOST_SPARKS
	spark.lifetime = 0.30
	spark.local_coords = false
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spark.visibility_aabb = AABB(Vector3.ONE * -6.0, Vector3.ONE * 12.0)
	return spark
