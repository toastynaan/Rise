class_name BarracksPiece
extends WorldPiece
## The barracks: a yard behind thick walls with two gateways. The last captain
## lies buried in it. Whoever touches his grave has to fight him.


func _init() -> void:
	radius = 11.0
	purpose = Purpose.FIGHT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level_box(spot.at, Vector2(20.0, 20.0), 3.0, NAN, spot.yaw)
	shape.paint_disc(WorldShape.WORN, spot.at, 7.0, 9.0)


func build(world: WorldFloor, spot: Spot) -> void:
	var mason: KingdomMason = KingdomMason.new(world, spot)
	var props: KingdomProps = (world as ForgottenKingdom).props
	# The front and the back have a wide gateway in the middle.
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			_add_double(mason, end * 6.75, side * 9.0, 0, KingdomShapes.Wall.PLAIN)
		for n in 4:
			var kind: KingdomShapes.Wall = KingdomShapes.Wall.WINDOW
			if n % 2 == 0:
				kind = KingdomShapes.Wall.PLAIN
			_add_double(mason, side * 9.0, (n - 1.5) * 4.5, 1, kind)
	for corner: Vector2 in [Vector2(-9.0, -9.0), Vector2(9.0, 9.0)]:
		WatchtowerPiece.add_tower(world, spot.out(corner.x, corner.y), Vector3(4.0, 12.0, 4.0), true)
	world.add_place("master_grave", spot.at, "The Last Captain", Color(0.55, 0.85, 0.95), spot.yaw)
	for side: float in [-1.0, 1.0]:
		_add_rack(world, spot.out(side * 7.4, 0.0), spot.yaw + PI * 0.5)
		props.add_heap(KingdomProps.Kind.BARREL, spot.out(side * 6.6, 6.4), 3, 1.2, spot.dice)
		props.add_heap(KingdomProps.Kind.CRATE, spot.out(side * 6.2, -6.2), 4, 1.5, spot.dice)


func _add_double(mason: KingdomMason, x: float, z: float, turn: int, kind: KingdomShapes.Wall) -> void:
	var foot: KingdomWall = mason.add_wall(x, z, turn, kind)
	mason.add_wall(x, z, turn, KingdomShapes.Wall.TOP_BROKEN, 2.4, KingdomMason.LOW).rest_on(foot)


## Old spears that lean against a beam. Only to look at.
func _add_rack(world: WorldFloor, at: Vector2, yaw: float) -> void:
	var wood: MeshBlocks = MeshBlocks.new()
	wood.add_box(Vector3(0.0, 1.1, 0.0), Vector3(3.6, 0.14, 0.14))
	for side: float in [-1.0, 1.0]:
		wood.add_box(Vector3(side * 1.7, 0.6, 0.0), Vector3(0.16, 1.4, 0.16))
	for n in 6:
		wood.add_limb(Vector3(-1.4 + 0.55 * n, 0.0, -0.4), Vector3(-1.4 + 0.55 * n + 0.1, 2.5, 0.25), 0.045, 0.045, 4)
	world.put(world.add_mesh(wood.make(), ForestLook.get_flat(KingdomLook.WOOD), Vector3.ZERO), at, yaw)
