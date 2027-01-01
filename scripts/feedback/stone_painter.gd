class_name StonePainter
extends MultiMeshInstance3D
## Draws the stones of a Debris Storm in one batch.
##
## Made in code by DebrisStorm, which calls show_stones() every physics
## tick. Between two ticks each stone is drawn on its way, so it moves
## smoothly at any frame rate.

const _MAX_STONES: int = 64

## Draws only the bones of a Bone Belt, or only the stones.
var shows_bones: bool = false

var _stones: Array[DebrisStorm.Stone] = []


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ForceLook.make_rock()
	multimesh.instance_count = _MAX_STONES
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))
	material_override = ForceLook.stone()
	if shows_bones:
		multimesh.mesh = BoneBelt.make_bundle()
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = preload("res://shaders/bone_prop.gdshader")
		material.set_shader_parameter("shine_strength", 0.6)
		material_override = material


func show_stones(stones: Array[DebrisStorm.Stone]) -> void:
	_stones = stones


func _process(_delta: float) -> void:
	global_transform = Transform3D.IDENTITY
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var count: int = 0
	for stone in _stones:
		if (stone.grave != null) != shows_bones or count >= _MAX_STONES:
			continue
		var axis: Vector3 = Vector3(0.4, 0.7, 0.6).normalized()
		if stone.is_flung:
			axis = stone.velocity.cross(Vector3.DOWN).normalized()
		var turned: Basis = Basis(axis, stone.turn).scaled(Vector3.ONE * stone.size)
		multimesh.set_instance_transform(count, Transform3D(turned, stone.previous.lerp(stone.position, fraction)))
		count += 1
	multimesh.visible_instance_count = count
