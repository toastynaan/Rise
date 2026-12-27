class_name ForestAir
extends Node3D
## The small things around the player that make the forest feel alive: grass
## and fireflies. Both move along with the camera, so a few thousand tufts
## cover the whole map.

const _TUFTS: int = 6500
const _SQUARE: float = 56.0
const _BLADES: int = 4
const _FIREFLIES: int = 70

@export var paths: Texture2D
@export var ground: GroundHeights

var _grass: ShaderMaterial = ShaderMaterial.new()
var _fireflies: GPUParticles3D


func _ready() -> void:
	_add_grass()
	_add_fireflies()


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var place: Vector3 = camera.global_position - camera.global_basis.z * 8.0
	_grass.set_shader_parameter("center", Vector2(place.x, place.z))
	_fireflies.global_position = ground.put(place) + Vector3.UP * 1.6


func _add_grass() -> void:
	_grass.shader = preload("res://shaders/grass.gdshader")
	_grass.set_shader_parameter("paths", paths)
	_grass.set_shader_parameter("ground_heights", ground.make_texture())
	_grass.set_shader_parameter("map_size", ForestGround.SIZE)
	_grass.set_shader_parameter("square", _SQUARE)
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = _make_tuft()
	batch.instance_count = _TUFTS
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 7
	for n in _TUFTS:
		var spot: Vector3 = Vector3(dice.randf() * _SQUARE, 0.0, dice.randf() * _SQUARE)
		batch.set_instance_transform(n, Transform3D(Basis(Vector3.UP, dice.randf() * TAU), spot))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = _grass
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-150.0, -1.0, -150.0), Vector3(300.0, 24.0, 300.0))
	add_child(node)


func _make_tuft() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in _BLADES:
		var angle: float = TAU * blade / _BLADES + blade * 0.4
		var side: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var out: Vector3 = Vector3(-side.z, 0.0, side.x)
		var root: Vector3 = out * 0.05
		tool.add_vertex(root - side * 0.035)
		tool.add_vertex(root + side * 0.035)
		tool.add_vertex(root + out * 0.2 + Vector3.UP * (0.42 + 0.06 * blade))
	return tool.commit()


func _add_fireflies() -> void:
	var motion: ParticleProcessMaterial = ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(24.0, 1.4, 24.0)
	motion.gravity = Vector3.ZERO
	motion.initial_velocity_min = 0.1
	motion.initial_velocity_max = 0.5
	motion.spread = 180.0
	motion.turbulence_enabled = true
	motion.turbulence_noise_strength = 0.6
	var dot: SphereMesh = SphereMesh.new()
	dot.radius = 0.035
	dot.height = 0.07
	dot.radial_segments = 4
	dot.rings = 2
	dot.material = ForestLook.make_glow(Color(0.62, 1.0, 0.45), 4.0)
	_fireflies = GPUParticles3D.new()
	_fireflies.amount = _FIREFLIES
	_fireflies.lifetime = 7.0
	_fireflies.preprocess = 6.0
	_fireflies.process_material = motion
	_fireflies.draw_pass_1 = dot
	_fireflies.visibility_aabb = AABB(Vector3(-30.0, -4.0, -30.0), Vector3(60.0, 8.0, 60.0))
	add_child(_fireflies)
