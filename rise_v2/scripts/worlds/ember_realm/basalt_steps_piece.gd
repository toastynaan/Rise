class_name BasaltStepsPiece
extends EmberPiece
## Six-sided columns of basalt that stand in the lava close together: a way
## across that never gives way, with holes to jump. High columns beside it show
## it from afar. It looks along the crossing and brings its own lava.

const _SIZE: float = 1.18
const _ROWS: int = 7
const _LANES: int = 5
const _HOLES: float = 0.16
const _TALL: int = 10


func _init() -> void:
	radius = 9.0
	purpose = Purpose.MOVEMENT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.dig_line(PackedVector2Array([spot.out(-5.5, 0.0), spot.out(5.5, 0.0)]), 4.4)
	for side: float in [-1.0, 1.0]:
		shape.level(spot.out(0.0, side * 8.0), 3.0, 4.0, 0.45)


func build(world: WorldFloor, spot: Spot) -> void:
	var height: float = world.shape.get_height(spot.out(0.0, 6.0))
	var body: StaticBody3D = StaticBody3D.new()
	world.add(body, "Steps")
	var columns: Array[Transform3D] = []
	for lane in _LANES:
		for row in range(-1, _ROWS + 1):
			var off: Vector2 = Vector2((lane - (_LANES - 1) * 0.5) * _SIZE * 1.53, (row + 0.5 * (lane % 2) - _ROWS * 0.5 + 0.25) * _SIZE * 1.77)
			if absi(lane - 2) == 2 and spot.dice.randf() < 0.3 or spot.dice.randf() < _HOLES:
				continue
			_add_column(body, columns, spot.out(off.x, off.y), spot.yaw, height + spot.dice.randf_range(-0.05, 0.03), _SIZE)
	for n in _TALL:
		var side: float = 1.0 - 2.0 * (n % 2)
		var at: Vector2 = spot.out(side * spot.dice.randf_range(5.6, 7.8), spot.dice.randf_range(-4.5, 4.5))
		_add_column(body, columns, at, spot.dice.randf() * TAU, height + spot.dice.randf_range(0.6, 5.5), spot.dice.randf_range(0.9, 1.5))
	world.add_batch(EmberShapes.get_hex(), EmberLook.get_bank(), columns)


func _add_column(body: StaticBody3D, columns: Array[Transform3D], at: Vector2, yaw: float, top: float, size: float) -> void:
	var tall: float = top - WorldShape.BOTTOM
	columns.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(size, tall, size)), Vector3(at.x, WorldShape.BOTTOM, at.y)))
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = size * 0.95
	shape.height = tall
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(at.x, WorldShape.BOTTOM + tall * 0.5, at.y)
	body.add_child(collider)
