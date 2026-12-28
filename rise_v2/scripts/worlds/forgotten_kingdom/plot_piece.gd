class_name PlotPiece
extends WorldPiece
## A plot where the house is gone. A king looks over the flowers, and between
## the last stones of the walls trees grow. Room to breathe between the
## streets, so it claims little and the city's trees move in.

const _CORNER: float = 6.0


func _init() -> void:
	radius = 5.0
	purpose = Purpose.SCENERY


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 4.0, 5.0)
	shape.paint_disc(WorldShape.WORN, spot.at, 2.4, 4.4)


func build(world: WorldFloor, spot: Spot) -> void:
	var props: KingdomProps = (world as ForgottenKingdom).props
	TopplingTower.raise_king(world, spot.at, 7.0, spot.yaw)
	for side: float in [-1.0, 1.0]:
		TopplingTower.raise_column(world, spot.out(side * _CORNER, -_CORNER * 0.6), 3.0 + spot.dice.randi_range(0, 2), 1.3)
		props.add_heap(KingdomProps.Kind.URN, spot.out(side * 2.6, -3.0), 2, 0.8, spot.dice)
	props.add_heap(KingdomProps.Kind.MUSHROOM, spot.out(3.5, 3.5), 4, 1.4, spot.dice)
