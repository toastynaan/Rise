class_name WatchtowerPiece
extends WorldPiece
## A watchtower. Shoot its foot away, and it falls over the way it was hit,
## onto the swarm and through the houses next to it.

const _TALL: float = 19.0


func _init() -> void:
	radius = 10.0
	purpose = Purpose.LANDMARK


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 7.5, 3.5)
	shape.paint_disc(WorldShape.WORN, spot.at, 4.6, 6.0)


func build(world: WorldFloor, spot: Spot) -> void:
	var mason: KingdomMason = KingdomMason.new(world, spot)
	var props: KingdomProps = (world as ForgottenKingdom).props
	TopplingTower.raise_tower(world, spot.at, Vector3(6.4, _TALL + spot.dice.randf_range(-2.0, 2.0), 6.4), spot.dice.randf() < 0.7)
	for side: int in [-1, 1]:
		mason.add_wall(side * 7.5, -4.5, 1, KingdomShapes.Wall.BROKEN, KingdomMason.LOW * spot.dice.randf_range(0.5, 0.95))
		mason.add_wall(side * 5.25, 7.5, 0, [KingdomShapes.Wall.WINDOW, KingdomShapes.Wall.BROKEN][spot.dice.randi_range(0, 1)])
	props.add_heap(KingdomProps.Kind.CRATE, spot.out(5.4, 4.6), 4, 1.6, spot.dice)
	props.add_heap(KingdomProps.Kind.BARREL, spot.out(-5.4, 4.8), 3, 1.4, spot.dice)
	props.add(KingdomProps.Kind.LAMP, spot.out(-4.0, -6.0), spot.dice.randf() * TAU)
