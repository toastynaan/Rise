class_name Torch
extends Node3D
## A wall torch: a bracket, a flame, sparks and a flickering light.
##
## Place it on a wall with its -Z axis pointing into the room. The parts
## are built in code. The light casts no shadow, so many torches are cheap.

@export var light_color: Color = Color(1.0, 0.56, 0.24)
@export var light_energy: float = 9.0
@export var light_range: float = 17.0

var _light: OmniLight3D
var _flame: MeshInstance3D
var _time: float = randf() * 100.0


func _ready() -> void:
	_add_bracket()
	_flame = _make_flame()
	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 0.6, -1.0)
	_light.light_color = light_color
	_light.omni_range = light_range
	_light.omni_attenuation = 1.1
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 45.0
	add_child(_light)
	_add_sparks()


func _process(delta: float) -> void:
	_time += delta
	var flicker: float = 0.86 + 0.1 * sin(_time * 11.0) + 0.07 * sin(_time * 23.7 + 1.3)
	_light.light_energy = light_energy * flicker
	_flame.scale = Vector3(0.9 + 0.15 * sin(_time * 17.0), 0.85 + 0.35 * flicker, 1.0)


func _add_bracket() -> void:
	var iron: StandardMaterial3D = StandardMaterial3D.new()
	iron.albedo_color = Color(0.07, 0.06, 0.06)
	iron.metallic = 0.6
	iron.roughness = 0.5
	var shaft: CylinderMesh = CylinderMesh.new()
	shaft.top_radius = 0.08
	shaft.bottom_radius = 0.035
	shaft.height = 0.6
	shaft.radial_segments = 8
	shaft.material = iron
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = shaft
	node.position = Vector3(0.0, 0.0, -0.17)
	node.rotation.x = -0.45
	add_child(node)


func _make_flame() -> MeshInstance3D:
	var fire: StandardMaterial3D = StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color(1.0, 0.72, 0.32) * 2.2
	var shape: SphereMesh = SphereMesh.new()
	shape.radius = 0.09
	shape.height = 0.42
	shape.radial_segments = 10
	shape.rings = 6
	shape.material = fire
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = shape
	node.position = Vector3(0.0, 0.42, -0.32)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _add_sparks() -> void:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 25.0
	process.initial_velocity_min = 0.4
	process.initial_velocity_max = 1.3
	process.gravity = Vector3(0.0, 0.8, 0.0)
	var spark: BoxMesh = BoxMesh.new()
	spark.size = Vector3.ONE * 0.022
	spark.material = (_flame.mesh as SphereMesh).material
	var emitter: GPUParticles3D = GPUParticles3D.new()
	emitter.process_material = process
	emitter.draw_pass_1 = spark
	emitter.amount = 6
	emitter.lifetime = 1.4
	emitter.position = _flame.position
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(emitter)
