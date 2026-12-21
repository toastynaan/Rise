class_name BloodSplats
extends MultiMeshInstance3D
## Blood on the floor. Every splat is drawn in one batch.
##
## Attach to a MultiMeshInstance3D child of Gore, named "Splats".
##
## Splats stay for the whole floor. There is room for `capacity` of them.
## After that, each new splat replaces the oldest one.

const SPLAT_SHADER: Shader = preload("res://shaders/blood_splat.gdshader")

@export var capacity: int = 2048

var _added: int = 0


func _ready() -> void:
	# Splats never move, so there is nothing for the engine to smooth.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = capacity
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))

	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SPLAT_SHADER
	material_override = material


## How many splats are on the floor right now.
func get_count() -> int:
	return mini(_added, capacity)


## Adds a splat. `position` is a point on the floor. `size` is in meters.
func add(position: Vector3, size: float) -> void:
	var slot: int = _added % capacity
	_added += 1
	# A tiny random lift stops overlapping splats from flickering.
	var lifted: Vector3 = position + Vector3.UP * randf_range(0.02, 0.05)
	var basis: Basis = Basis(Vector3.UP, randf() * TAU).scaled(Vector3(size, 1.0, size))
	multimesh.set_instance_transform(slot, Transform3D(basis, lifted))
	multimesh.set_instance_custom_data(slot, Color(randf(), 0.0, 0.0, 0.0))
	multimesh.visible_instance_count = get_count()
