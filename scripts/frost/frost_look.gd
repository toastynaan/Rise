class_name FrostLook
extends RefCounted
## The shapes and materials that Frost's effects share. Visual only.
##
## Batches of ice are made with PooledBatch. Each copy gives the shader its
## tint as the colour and Color(seed, glow, 0, 0) as the four numbers.

const _ICE_SHADER: Shader = preload("res://shaders/ice.gdshader")
const TINT: Color = Color(0.9, 1.0, 1.0)
## Ice with flesh frozen into it.
const FLESH_TINT: Color = Color(0.72, 0.11, 0.12)

## Ice made of blood. See RedSpikes.
const RED_TINT: Color = Color(0.8, 0.045, 0.05)

const _CRYSTAL_SHADER: Shader = preload("res://schools/water/shared/crystal.gdshader")

static var _ice: ShaderMaterial
static var _crystal: ShaderMaterial
static var _tall_spike: ArrayMesh
static var _spike: ArrayMesh
static var _cluster: ArrayMesh
static var _chunk: ArrayMesh
static var _shard: ArrayMesh
static var _dot: GradientTexture2D


## The one material of all solid ice.
static func ice() -> ShaderMaterial:
	if _ice == null:
		_ice = ShaderMaterial.new()
		_ice.shader = _ICE_SHADER
	return _ice


## For big lumps in a batch. They dissolve well before the camera.
static func ice_block() -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _ICE_SHADER
	material.set_shader_parameter("near_fade", 8.0)
	return material


## The same for a mesh that stands alone, not in a batch.
static func ice_single(grain: float = 1.4) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _ICE_SHADER
	material.set_shader_parameter("use_single_tint", true)
	material.set_shader_parameter("grain", grain)
	return material


## Clear ice, for everything that is made of crystals.
static func crystal() -> ShaderMaterial:
	if _crystal == null:
		_crystal = ShaderMaterial.new()
		_crystal.shader = _CRYSTAL_SHADER
	return _crystal


## The same for a mesh that stands alone, not in a batch.
static func crystal_single(foot_light: float = 0.4) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _CRYSTAL_SHADER
	material.set_shader_parameter("is_single", true)
	material.set_shader_parameter("foot_light", foot_light)
	return material


## A long crystal 1 m high with two short ones at its foot. Together they are 1 m wide.
static func get_tall_spike() -> ArrayMesh:
	if _tall_spike == null:
		var tool: SurfaceTool = _begin()
		_add_crystal(tool, Transform3D.IDENTITY, 0.32, 1.0, 5, 0.24)
		_add_crystal(tool, Transform3D(Basis(Vector3.BACK, -0.42), Vector3(0.16, 0.0, 0.08)), 0.19, 0.52, 5, 0.28)
		_add_crystal(tool, Transform3D(Basis(Vector3(0.6, 0.0, 0.8).normalized(), 0.50), Vector3(-0.15, 0.0, -0.10)), 0.16, 0.38, 4, 0.30)
		_tall_spike = _finish(tool)
	return _tall_spike


## A crystal 1 m high on a foot 1 m wide, standing on its origin.
static func get_spike() -> ArrayMesh:
	if _spike == null:
		var tool: SurfaceTool = _begin()
		_add_crystal(tool, Transform3D.IDENTITY, 0.5, 1.0, 6)
		_spike = _finish(tool)
	return _spike


## The crystals that hold a statue of body size 1 to the floor, and a few
## that stick out of its back and shoulders.
static func get_cluster() -> ArrayMesh:
	if _cluster == null:
		var random: RandomNumberGenerator = RandomNumberGenerator.new()
		random.seed = 11
		var tool: SurfaceTool = _begin()
		for n in 8:
			var turn: Basis = Basis(Vector3.UP, TAU * n / 8.0 + random.randf_range(-0.25, 0.25))
			var lean: Basis = turn * Basis(Vector3.RIGHT, random.randf_range(0.35, 0.8))
			_add_crystal(tool, Transform3D(lean, turn * Vector3(0.0, -0.05, 0.14)), random.randf_range(0.08, 0.14), random.randf_range(0.35, 0.75), 5)
		for n in 5:
			var turn: Basis = Basis(Vector3.UP, PI + random.randf_range(-1.5, 1.5))
			var lean: Basis = turn * Basis(Vector3.RIGHT, random.randf_range(0.6, 1.3))
			_add_crystal(tool, Transform3D(lean, turn * Vector3(random.randf_range(-0.15, 0.15), random.randf_range(0.95, 1.45), 0.06)), random.randf_range(0.04, 0.07), random.randf_range(0.2, 0.36), 5)
		_cluster = _finish(tool)
	return _cluster


## A broken lump of ice about 1 m across.
static func get_chunk() -> ArrayMesh:
	if _chunk == null:
		_chunk = ForceLook.make_rock()
	return _chunk


## A long splinter that points along -Z, 1 m long.
static func get_shard() -> ArrayMesh:
	if _shard == null:
		var tool: SurfaceTool = _begin()
		var ahead: Basis = Basis(Vector3.RIGHT, -PI * 0.5)
		_add_crystal(tool, Transform3D(ahead, Vector3.ZERO), 0.11, 0.65, 5)
		_add_crystal(tool, Transform3D(ahead * Basis(Vector3.RIGHT, PI), Vector3.ZERO), 0.11, 0.35, 5)
		_shard = _finish(tool)
	return _shard


## Any shape made of crystals. Each part is [foot, direction, radius, length].
static func make_crystals(parts: Array[Array]) -> ArrayMesh:
	var tool: SurfaceTool = _begin()
	for part in parts:
		_add_crystal(tool, Transform3D(Basis(Quaternion(Vector3.UP, part[1])), part[0]), part[2], part[3], 5)
	return _finish(tool)


## Small glinting flakes for a particle emitter.
static func make_flake(size: float, strength: float = 1.0) -> QuadMesh:
	var flake: QuadMesh = QuadMesh.new()
	flake.size = Vector2.ONE * size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.82, 0.94, 1.0, strength)
	material.albedo_texture = _get_dot()
	# Flakes right before the camera would be big white discs.
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 1.5
	material.distance_fade_max_distance = 5.0
	flake.material = material
	return flake


static func shrink_over_life() -> CurveTexture:
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.6, 0.8))
	curve.add_point(Vector2(1.0, 0.0))
	var texture: CurveTexture = CurveTexture.new()
	texture.curve = curve
	return texture


static func _get_dot() -> GradientTexture2D:
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.gradient = Gradient.new()
		_dot.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(0.4, 0.7, 0.95, 0.9), Color(0.4, 0.7, 0.95, 0.0)])
		_dot.gradient.offsets = PackedFloat32Array([0.0, 0.5, 0.62, 0.8])
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 32
		_dot.height = 32
	return _dot


static func _begin() -> SurfaceTool:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	return tool


static func _finish(tool: SurfaceTool) -> ArrayMesh:
	tool.generate_normals()
	return tool.commit()


## A column with a slanted point, growing along +Y. `neck` is how far up it is widest.
## UV.x goes across each face, UV.y up.
static func _add_crystal(tool: SurfaceTool, at: Transform3D, radius: float, height: float, sides: int, neck: float = 0.42) -> void:
	var tip: Vector3 = Vector3(radius * 0.25, height, 0.0)
	for n in sides:
		var rows: Array[Array] = []
		for corner: int in [n, n + 1]:
			var way: Vector3 = Vector3(cos(TAU * corner / sides), 0.0, sin(TAU * corner / sides)) * radius
			rows.append([way * 0.8, way + Vector3.UP * height * (neck + 0.12 * (corner % sides % 2))])
		for place: Vector3i in [Vector3i(0, 0, 0), Vector3i(1, 1, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(1, 1, 0)]:
			var point: Vector3 = tip if place.z == 1 else rows[place.x][place.y]
			tool.set_uv(Vector2(0.5 if place.z == 1 else float(place.x), point.y / height))
			tool.add_vertex(at * point)
