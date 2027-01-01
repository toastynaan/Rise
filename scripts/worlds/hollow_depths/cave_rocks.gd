class_name CaveRocks
extends RefCounted
## Rock that nothing breaks: the giant pillars and the lumps around a hollow.
## What one sees and what one bumps into are made together.


## A pillar that goes up into the dark. `waist` is its radius at its thinnest.
static func add_pillar(world: WorldFloor, at: Vector2, waist: float, height: float, kind: int, yaw: float) -> void:
	var mesh: MeshInstance3D = world.add_mesh(CaveShapes.get_pillar(kind, waist, height), DepthsLook.get_giant(), world.on_ground(at), Vector3(0.0, yaw, 0.0))
	mesh.extra_cull_margin = 4.0
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = waist * 1.32
	shape.height = 14.0
	_add_body(world, at, shape, 5.0)


## A block with steep sides and a broad top. `size` is width, height, depth.
static func add_lump(world: WorldFloor, at: Vector2, size: Vector3, yaw: float) -> void:
	var middle: Vector3 = world.on_ground(at) + Vector3.UP * size.y * 0.46
	var mesh: MeshInstance3D = world.add_mesh(RockShapes.get_cliff(), DepthsLook.get_giant(false), middle, Vector3(0.0, yaw, 0.0))
	mesh.scale = size
	var shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	var points: PackedVector3Array = PackedVector3Array()
	for n in 8:
		var out: Vector2 = Vector2.from_angle(TAU * n / 8.0) * Vector2(size.x, size.z) * 0.44
		points.append(Vector3(out.x, -size.y * 0.5, out.y))
		points.append(Vector3(out.x * 0.86, size.y * 0.44, out.y * 0.86))
	shape.points = points
	var body: StaticBody3D = _add_body(world, at, shape, size.y * 0.46)
	body.rotation.y = yaw


static func _add_body(world: WorldFloor, at: Vector2, shape: Shape3D, above: float) -> StaticBody3D:
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = above
	var body: StaticBody3D = StaticBody3D.new()
	body.add_child(collider)
	return world.put(world.add(body, "Rock"), at) as StaticBody3D
