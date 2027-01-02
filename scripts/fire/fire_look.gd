class_name FireLook
extends RefCounted
## The shapes and materials that Fire's effects share: balls of fire and
## curtains of flame. Visual only.

const HOLY_DEEP: Color = Color(1.0, 0.5, 0.1)
const HOLY_MID: Color = Color(1.0, 0.76, 0.36)
const HOLY_CORE: Color = Color(1.0, 0.98, 0.9)
const _WALL_SHADER: Shader = preload("res://shaders/fire_wall.gdshader")
const _BALL_SHADER: Shader = preload("res://shaders/fire_ball.gdshader")

static var _tube: CylinderMesh
static var _funnel: CylinderMesh
static var _sphere: SphereMesh
static var _dot: GradientTexture2D


## A curtain of flame for an open cylinder. `girth` is how many tongues of
## flame fit around it, `twist` turns them, `fullness` 1 burns to the top.
static func wall(girth: float, twist: float = 0.0, fullness: float = 0.0) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _WALL_SHADER
	material.set_shader_parameter("girth", girth)
	material.set_shader_parameter("twist", twist)
	material.set_shader_parameter("fullness", fullness)
	material.set_shader_parameter("seed", randf() * 10.0)
	return material


## White and gold in place of red, for the holy fire of Divine Flame.
static func make_holy(material: ShaderMaterial) -> void:
	material.set_shader_parameter("deep_color", HOLY_DEEP)
	material.set_shader_parameter("mid_color", HOLY_MID)
	material.set_shader_parameter("core_color", HOLY_CORE)


static func ball(grain: float = 2.0) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _BALL_SHADER
	material.set_shader_parameter("grain", grain)
	material.set_shader_parameter("seed", randf() * 10.0)
	return material


## An open cylinder 1 m high with radius 1, standing on its origin when
## moved up by half its height.
static func tube() -> CylinderMesh:
	if _tube == null:
		_tube = _make_tube(1.0, 1.0)
	return _tube


## The same, narrow at the foot and wide at the top.
static func funnel() -> CylinderMesh:
	if _funnel == null:
		_funnel = _make_tube(1.0, 0.35)
	return _funnel


static func sphere() -> SphereMesh:
	if _sphere == null:
		_sphere = SphereMesh.new()
		_sphere.radius = 1.0
		_sphere.height = 2.0
		_sphere.radial_segments = 28
		_sphere.rings = 14
	return _sphere


static func make_visual(mesh: Mesh, material: Material) -> MeshInstance3D:
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return visual


## Glowing sparks for a particle emitter.
static func make_spark_mesh(size: float) -> QuadMesh:
	var spark: QuadMesh = QuadMesh.new()
	spark.size = Vector2.ONE * size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.albedo_color = Color(1.0, 0.5, 0.14) * 1.9
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = _get_dot()
	spark.material = material
	return spark


## A round dot with a hard border, white in the middle and red outside.
static func _get_dot() -> GradientTexture2D:
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.gradient = Gradient.new()
		_dot.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(0.8, 0.2, 0.05, 0.9), Color(0.8, 0.2, 0.05, 0.0)])
		_dot.gradient.offsets = PackedFloat32Array([0.0, 0.5, 0.62, 0.8])
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 32
		_dot.height = 32
	return _dot


## How sparks move: up and out from a ball of `radius`, slowing and dying.
static func make_spark_process(radius: float, speed: float, spread: float) -> ParticleProcessMaterial:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = radius
	process.direction = Vector3.UP
	process.spread = spread
	process.initial_velocity_min = speed * 0.3
	process.initial_velocity_max = speed
	process.damping_min = 1.0
	process.damping_max = 3.0
	process.gravity = Vector3(0.0, -1.5, 0.0)
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 1.6
	process.turbulence_noise_scale = 3.0
	process.scale_min = 0.5
	process.scale_max = 1.3
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	var texture: CurveTexture = CurveTexture.new()
	texture.curve = shrink
	process.scale_curve = texture
	return process


static func _make_tube(top: float, bottom: float) -> CylinderMesh:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = 1.0
	mesh.radial_segments = 32
	mesh.rings = 6
	mesh.cap_top = false
	mesh.cap_bottom = false
	return mesh
