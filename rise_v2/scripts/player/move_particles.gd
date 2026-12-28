class_name MoveParticles
extends RefCounted
## Makes the small things that fly when a move is done: dust, bits of bone,
## chips of bark and the fire of an extra jump. All are flat shapes with
## corners, like the rest of the hero's dust. MoveShapes keeps and fires them.
##
## Each emitter fires away from its own up: turn it, and the burst turns too.

## Nearly grey and thin, so that it takes on the colour of any ground.
const _DUST: Color = Color(0.45, 0.43, 0.39, 0.24)
const _BONE: Color = Color(0.93, 0.89, 0.78, 1.0)
const _BARK: Color = Color(0.50, 0.42, 0.33, 1.0)
## The inner corners of make_flat_shape() that turn five points into a plain
## shape with five sides.
const _FIVE_SIDES: float = 0.81
## The fire of his eyes. See RisenEyeFire. Less bright, because these flames
## are much bigger than the sparks there.
const _FIRE_HOT: Color = Color(1.0, 0.22, 0.03, 1.0)
const _FIRE_COLD: Color = Color(0.9, 0.08, 0.01, 0.0)


## Runs out to all sides, flat, and all at nearly one speed, so it stays a
## ring. It moves along when the emitter does.
static func make_ring_dust(speed: float, amount: int) -> GPUParticles3D:
	var process: ParticleProcessMaterial = _make_process(Vector3.RIGHT, 180.0, speed * 0.94, speed)
	process.flatness = 1.0
	process.damping_min = speed * 1.25
	process.damping_max = speed * 1.35
	process.scale_max = 1.5
	var emitter: GPUParticles3D = _make_emitter(process, make_flat_shape(5, _FIVE_SIDES), 0.14, _DUST, amount, 0.5)
	emitter.local_coords = true
	return emitter


## Out behind him, low over the ground.
static func make_fan() -> GPUParticles3D:
	var process: ParticleProcessMaterial = _make_process(Vector3(0.0, 0.2, 1.0), 65.0, 2.5, 7.5)
	process.flatness = 0.75
	# From under the whole body. Out of one point it would start as a ball.
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.45, 0.04, 0.35)
	process.damping_min = 7.0
	process.damping_max = 10.0
	process.scale_min = 0.8
	process.scale_max = 1.8
	return _make_emitter(process, make_flat_shape(5, _FIVE_SIDES), 0.14, _DUST, 16, 0.5)


static func make_bones() -> GPUParticles3D:
	var process: ParticleProcessMaterial = _make_process(Vector3.UP, 78.0, 2.5, 5.0)
	process.gravity = Vector3(0.0, -14.0, 0.0)
	return _make_emitter(process, make_flat_shape(2, 0.4), 0.075, _BONE, 11, 0.5)


## Off the wall, which the emitter's up points away from.
static func make_chips() -> GPUParticles3D:
	var process: ParticleProcessMaterial = _make_process(Vector3.UP, 62.0, 2.0, 5.0)
	process.gravity = Vector3(0.0, -13.0, 0.0)
	return _make_emitter(process, make_flat_shape(2, 0.4), 0.08, _BARK, 10, 0.5)


## Under the feet of someone who jumps on nothing.
static func make_fire() -> GPUParticles3D:
	var process: ParticleProcessMaterial = _make_process(Vector3.DOWN, 88.0, 1.5, 4.2)
	process.emission_sphere_radius = 0.25
	process.damping_min = 5.0
	process.damping_max = 8.0
	process.gravity = Vector3(0.0, 2.0, 0.0)
	# Flames stand up. Only dust and chips tumble.
	process.angle_min = -30.0
	process.angle_max = 30.0
	var emitter: GPUParticles3D = _make_emitter(process, make_flat_shape(2, 0.3), 0.19, Color.WHITE, 16, 0.4)
	process.color_ramp = _make_fade(_FIRE_HOT, _FIRE_COLD, true)
	(emitter.material_override as StandardMaterial3D).vertex_color_is_srgb = false
	return emitter


## A flat shape with `points` corners, each 1 m from the middle, and a corner
## at `inner` between every two. It stands upright and faces +Z. Four points
## make a star and two a slim diamond.
static func make_flat_shape(points: int, inner: float) -> ArrayMesh:
	var count: int = points * 2
	var corners: PackedVector3Array = PackedVector3Array([Vector3.ZERO])
	var order: PackedInt32Array = PackedInt32Array()
	for n in count:
		var reach: float = 1.0
		if n % 2 == 1:
			reach = inner
		corners.append(Vector3(sin(TAU * n / count), cos(TAU * n / count), 0.0) * reach)
		order.append_array([0, n + 1, (n + 1) % count + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_INDEX] = order
	var shape: ArrayMesh = ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return shape


static func make_flat_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material


static func _make_process(way: Vector3, spread: float, slow: float, fast: float) -> ParticleProcessMaterial:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.12
	process.direction = way
	process.spread = spread
	process.initial_velocity_min = slow
	process.initial_velocity_max = fast
	process.gravity = Vector3.ZERO
	process.angle_max = 360.0
	process.scale_min = 0.6
	process.scale_max = 1.2
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.6, 0.8))
	shrink.add_point(Vector2(1.0, 0.0))
	var texture: CurveTexture = CurveTexture.new()
	texture.curve = shrink
	process.scale_curve = texture
	return process


static func _make_fade(first: Color, last: Color, is_bright: bool) -> GradientTexture1D:
	var fade: Gradient = Gradient.new()
	fade.set_color(0, first)
	fade.set_color(1, last)
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = fade
	ramp.use_hdr = is_bright
	return ramp


## `size` is from the middle of a piece to its point, in meters.
static func _make_emitter(process: ParticleProcessMaterial, piece: ArrayMesh, size: float, color: Color, amount: int, seconds: float) -> GPUParticles3D:
	process.color_ramp = _make_fade(color, Color(color, 0.0), false)
	process.scale_min *= size
	process.scale_max *= size
	var look: StandardMaterial3D = make_flat_material(Color.WHITE)
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.billboard_keep_scale = true
	var emitter: GPUParticles3D = GPUParticles3D.new()
	emitter.material_override = look
	emitter.process_material = process
	emitter.draw_pass_1 = piece
	emitter.amount = amount
	emitter.lifetime = seconds
	emitter.one_shot = true
	emitter.explosiveness = 0.95
	emitter.emitting = false
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.visibility_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	return emitter
