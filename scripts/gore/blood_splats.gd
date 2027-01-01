class_name BloodSplats
extends MultiMeshInstance3D
## Blood on the floor and the walls. Every splat is drawn in one batch.
##
## Attach to a MultiMeshInstance3D child of Gore, named "Splats".
##
## Splats stay for the whole floor. There is room for `capacity` of them.
## After that, each new splat replaces the oldest one.

const SPLAT_SHADER: Shader = preload("res://shaders/blood_splat.gdshader")

## Clear means the red of blood. Stone, wax and stars leave other colours.
const _BLOOD: Color = Color(0.0, 0.0, 0.0, 0.0)
## Seconds a pool under a body takes to spread.
const _POOL_TIME: float = 2.5

@export var capacity: int = 4096

var _added: int = 0
## Pools that are still spreading: [slot, transform at full size, age].
var _pools: Array[Array] = []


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


func _process(delta: float) -> void:
	for n in range(_pools.size() - 1, -1, -1):
		var pool: Array = _pools[n]
		pool[2] += delta / _POOL_TIME
		var share: float = 1.0 - pow(1.0 - minf(pool[2], 1.0), 2.0)
		var place: Transform3D = pool[1]
		multimesh.set_instance_transform(pool[0], Transform3D(place.basis * Basis.from_scale(Vector3(share, 1.0, share)), place.origin))
		if pool[2] >= 1.0:
			_pools.remove_at(n)


## How many splats are on the floor right now.
func get_count() -> int:
	return mini(_added, capacity)


## Adds a splat. `position` is a point on the floor. `size` is in meters.
func add(position: Vector3, size: float, color: Color = _BLOOD) -> void:
	var slot: int = _added % capacity
	_added += 1
	# A tiny random lift stops overlapping splats from flickering.
	var lifted: Vector3 = position + Vector3.UP * randf_range(0.02, 0.05)
	var basis: Basis = GroundTilt.get_basis(self, position) * Basis(Vector3.UP, randf() * TAU).scaled(Vector3(size, 1.0, size))
	multimesh.set_instance_transform(slot, Transform3D(basis, lifted))
	multimesh.set_instance_custom_data(slot, _describe(color))
	multimesh.visible_instance_count = get_count()


## Adds a splat to a wall. `normal` points away from the wall.
func add_on_wall(position: Vector3, normal: Vector3, size: float, color: Color = _BLOOD) -> void:
	var slot: int = _added % capacity
	_added += 1
	var side: Vector3 = normal.cross(Vector3.UP).normalized()
	var basis: Basis = Basis(side * size, normal, side.cross(normal) * size * 1.3)
	multimesh.set_instance_transform(slot, Transform3D(basis, position + normal * randf_range(0.02, 0.05)))
	multimesh.set_instance_custom_data(slot, _describe(color))
	multimesh.visible_instance_count = get_count()


## Adds a splat that spreads slowly, for blood running out of a body.
func add_pool(position: Vector3, size: float, color: Color = _BLOOD) -> void:
	var slot: int = _added % capacity
	add(position, size, color)
	_pools.append([slot, multimesh.get_instance_transform(slot), 0.0])


## What the shader gets: a random number, and a colour if it is not blood.
func _describe(color: Color) -> Color:
	if color.a <= 0.0:
		return Color(randf(), 0.0, 0.0, 0.0)
	var paint: Color = color.srgb_to_linear()
	return Color(randf(), paint.r, paint.g, paint.b)
