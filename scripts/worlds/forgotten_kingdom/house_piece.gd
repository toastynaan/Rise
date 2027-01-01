class_name HousePiece
extends WorldPiece
## A block of old houses: one large house, two small ones, or a house with a
## yard. Their roofs fall in when a wall below them goes. Urns and barrels
## stand in them, and now and then a chest.

var has_chest: bool = false
## From 0 to 1, how much has fallen already.
var ruin: float = 0.28


func _init() -> void:
	radius = 10.5
	purpose = Purpose.SCENERY


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level_box(spot.at, Vector2(18.0, 18.0), 3.0, NAN, spot.yaw)


func build(world: WorldFloor, spot: Spot) -> void:
	var mason: KingdomMason = KingdomMason.new(world, spot)
	var props: KingdomProps = (world as ForgottenKingdom).props
	var chest: Vector2 = Vector2(0.0, 1.5)
	match spot.dice.randi_range(0, 2):
		0:
			mason.add_house(Vector2.ZERO, Vector2i(4, 3), {"storeys": 2, "roof": 0.75, "ruin": ruin, "doors": [0, 2]})
			props.add_heap(KingdomProps.Kind.BARREL, spot.out(-6.0, 3.5), 3, 1.6, spot.dice)
		1:
			mason.add_house(Vector2(0.0, -5.0), Vector2i(4, 2), {"storeys": 2, "roof": 0.8, "ruin": ruin, "doors": [0, 2]})
			mason.add_house(Vector2(-2.25, 6.75), Vector2i(3, 1), {"storeys": 1, "roof": 0.0, "ruin": ruin + 0.25, "doors": [0, 2]})
			chest = Vector2(0.0, -5.0)
			props.add_heap(KingdomProps.Kind.CRATE, spot.out(7.0, 6.0), 4, 1.8, spot.dice)
		2:
			mason.add_house(Vector2(-4.5, -2.25), Vector2i(2, 3), {"storeys": 2, "roof": 0.85, "ruin": ruin, "doors": [1, 3]})
			mason.add_wall(6.75, -9.0, 0, KingdomShapes.Wall.BROKEN)
			mason.add_wall(6.75, 6.75, 0, KingdomShapes.Wall.WINDOW)
			mason.add_wall(9.0, 4.5, 1, KingdomShapes.Wall.BROKEN)
			chest = Vector2(-4.5, -2.25)
			props.add_heap(KingdomProps.Kind.CRATE, spot.out(6.0, 3.6), 4, 2.0, spot.dice)
	props.add_heap(KingdomProps.Kind.URN, spot.out(chest.x + 2.0, chest.y - 2.0), 4, 2.2, spot.dice)
	props.add_heap(KingdomProps.Kind.MUSHROOM, spot.out(9.4, -8.4), 3, 1.3, spot.dice)
	if has_chest:
		world.add_chest(spot.out(chest.x, chest.y))
