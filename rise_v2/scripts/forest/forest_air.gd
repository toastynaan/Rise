class_name ForestAir
extends Node3D
## The small things around the player that make the forest feel alive: grass,
## pale flowers, fireflies and a few butterflies. All of them move along with
## the camera, so a few thousand tufts cover the whole map.

const _TUFTS: int = 5200
const _FLOWERS: int = 420
const _SQUARE: float = 56.0
const _BLADES: int = 4
const _FIREFLIES: int = 34
const _BUTTERFLIES: int = 7

@export var paths: Texture2D
@export var ground: GroundHeights

var _growing: Array[ShaderMaterial] = []
var _flying: Array[GPUParticles3D] = []


func _ready() -> void:
	_add_growth(ForestLook.get_grass(), _make_tuft(), _TUFTS, 7)
	_add_growth(ForestLook.get_flowers(), _make_flower(), _FLOWERS, 8)
	_add_fireflies()
	_add_butterflies()


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var place: Vector3 = camera.global_position - camera.global_basis.z * 8.0
	for material in _growing:
		material.set_shader_parameter("center", Vector2(place.x, place.z))
	for swarm in _flying:
		swarm.global_position = ground.put(place) + Vector3.UP * 1.6


## Scatters `count` of one plant over the square around the camera.
func _add_growth(material: ShaderMaterial, plant: ArrayMesh, count: int, luck: int) -> void:
	material.set_shader_parameter("paths", paths)
	material.set_shader_parameter("ground_heights", ground.make_texture())
	material.set_shader_parameter("map_size", ForestGround.SIZE)
	material.set_shader_parameter("square", _SQUARE)
	_growing.append(material)
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = plant
	batch.instance_count = count
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = luck
	for n in count:
		var spot: Vector3 = Vector3(dice.randf() * _SQUARE, 0.0, dice.randf() * _SQUARE)
		batch.set_instance_transform(n, Transform3D(Basis(Vector3.UP, dice.randf() * TAU), spot))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-150.0, -1.0, -150.0), Vector3(300.0, 24.0, 300.0))
	add_child(node)


## A few broad blades. UV.y is 0 at the root and 1 at the tip.
func _make_tuft() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in _BLADES:
		var angle: float = TAU * blade / _BLADES + blade * 0.4
		var side: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var out: Vector3 = Vector3(-side.z, 0.0, side.x)
		_add_blade(tool, out * 0.06, side * 0.055, out * 0.24 + Vector3.UP * (0.40 + 0.07 * blade))
	return tool.commit()


## A thin stem with a small open star on top.
func _make_flower() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: Vector3 = Vector3(0.03, 0.42, 0.0)
	_add_blade(tool, Vector3.ZERO, Vector3(0.012, 0.0, 0.0), top * 1.02, 0.6)
	for petal in 5:
		var angle: float = TAU * petal / 5.0
		var out: Vector3 = Vector3(cos(angle), 0.35, sin(angle)) * 0.085
		var side: Vector3 = Vector3(-sin(angle), 0.0, cos(angle)) * 0.035
		for corner: Vector3 in [top, top + out * 0.7 - side, top + out * 0.7 + side, top + out * 0.7 - side, top + out * 1.3, top + out * 0.7 + side]:
			tool.set_uv(Vector2(0.0, 1.0))
			tool.add_vertex(corner)
	return tool.commit()


func _add_blade(tool: SurfaceTool, root: Vector3, half: Vector3, tip: Vector3, tip_shade: float = 1.0) -> void:
	tool.set_uv(Vector2.ZERO)
	tool.add_vertex(root - half)
	tool.set_uv(Vector2.ZERO)
	tool.add_vertex(root + half)
	tool.set_uv(Vector2(0.0, tip_shade))
	tool.add_vertex(root + tip)


func _add_fireflies() -> void:
	var dot: SphereMesh = SphereMesh.new()
	dot.radius = 0.035
	dot.height = 0.07
	dot.radial_segments = 4
	dot.rings = 2
	dot.material = ForestLook.make_glow(ForestLook.GOLD, 3.0)
	_add_swarm(dot, _FIREFLIES, 0.5, 0.6)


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


func _add_swarm(shape: Mesh, count: int, speed: float, drift: float) -> void:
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
	swarm.visibility_aabb = AABB(Vector3(-30.0, -4.0, -30.0), Vector3(60.0, 8.0, 60.0))
	add_child(swarm)
	_flying.append(swarm)
