class_name BossBreath
extends GPUParticles3D
## The fire that comes out of a boss's mouth. Visual only, see
## BossAttacks.breath(). It hangs on the head, so it goes where the head turns.
##
## BossBreath.start() makes it, stop() lets the last of it burn out.

const _SPEED: float = 24.0


static func start(mouth: Node3D, reach: float, half_degrees: float, color: Color) -> BossBreath:
	var fire: BossBreath = BossBreath.new()
	fire._build(reach, half_degrees, color)
	mouth.add_child(fire)
	fire.global_basis = mouth.global_basis.orthonormalized()
	return fire


func stop() -> void:
	emitting = false
	get_tree().create_timer(lifetime + 0.1).timeout.connect(queue_free)


func _build(reach: float, half_degrees: float, color: Color) -> void:
	amount = 420
	lifetime = reach / _SPEED * 1.25
	local_coords = false
	visibility_aabb = AABB(Vector3.ONE * -reach, Vector3.ONE * reach * 2.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	# It leaves the mouth forward and a little down.
	process.direction = Vector3(0.0, -0.28, -1.0)
	process.spread = half_degrees * 0.7
	process.flatness = 0.55
	process.initial_velocity_min = _SPEED * 0.75
	process.initial_velocity_max = _SPEED * 1.1
	process.damping_min = 6.0
	process.damping_max = 12.0
	process.gravity = Vector3(0.0, 3.0, 0.0)
	process.angle_min = 0.0
	process.angle_max = 360.0
	process.scale_min = 0.5
	process.scale_max = 1.9
	var size: Curve = Curve.new()
	size.add_point(Vector2(0.0, 0.25))
	size.add_point(Vector2(0.55, 1.0))
	size.add_point(Vector2(1.0, 0.1))
	var size_texture: CurveTexture = CurveTexture.new()
	size_texture.curve = size
	process.scale_curve = size_texture
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.65, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 0.95, 0.75), color.lightened(0.25), color, Color(0.10, 0.07, 0.07)])
	var fade_texture: GradientTexture1D = GradientTexture1D.new()
	fade_texture.gradient = fade
	process.color_ramp = fade_texture
	process_material = process
	# Flat pieces with hard edges, like everything else that burns here.
	var flake: SphereMesh = SphereMesh.new()
	flake.radius = 0.55
	flake.height = 1.1
	flake.radial_segments = 5
	flake.rings = 2
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	flake.material = material
	draw_pass_1 = flake
