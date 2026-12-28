class_name SmithyPiece
extends WorldPiece
## The royal smithy. Its fire never went out. Walls on two sides, a roof over
## the store, and the forge in the open.


func _init() -> void:
	radius = 10.0
	purpose = Purpose.REWARD


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level_box(spot.at, Vector2(17.0, 17.0), 3.0, NAN, spot.yaw)
	shape.paint_disc(WorldShape.WORN, spot.at, 5.5, 7.5)


func build(world: WorldFloor, spot: Spot) -> void:
	var mason: KingdomMason = KingdomMason.new(world, spot)
	var props: KingdomProps = (world as ForgottenKingdom).props
	mason.add_house(Vector2(-4.5, 4.5), Vector2i(2, 2), {"storeys": 1, "roof": 1.0, "ruin": 0.12, "doors": [0, 1]})
	for n in 2:
		mason.add_wall(6.75 - n * 4.5, 9.0, 0, [KingdomShapes.Wall.WINDOW, KingdomShapes.Wall.BROKEN][n])
	mason.add_wall(9.0, 6.75, 1, KingdomShapes.Wall.PLAIN)
	mason.add_wall(9.0, 2.25, 1, KingdomShapes.Wall.BROKEN)
	world.add_place("forge", spot.out(2.2, -1.0), "The Royal Forge", Color(1.0, 0.52, 0.2), spot.yaw)
	props.add_heap(KingdomProps.Kind.BARREL, spot.out(6.6, 6.4), 4, 1.5, spot.dice)
	props.add_heap(KingdomProps.Kind.CRATE, spot.out(-3.0, -5.0), 5, 2.0, spot.dice)
	props.add_heap(KingdomProps.Kind.URN, spot.out(-5.0, 4.0), 4, 1.8, spot.dice)
