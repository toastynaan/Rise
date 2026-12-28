class_name DepthsSpirePiece
extends WorldPiece
## A spire of 24 m that falls when its foot is broken, and flattens everything
## in a line. It stands where it can reach a lower terrace.

func _init() -> void:
	radius = 6.0
	purpose = Purpose.LANDMARK


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 4.0, 2.5)


func build(world: WorldFloor, spot: Spot) -> void:
	GreatSpire.stand(world, spot.at, spot.dice.randf_range(20.0, 28.0))
	DepthsProps.of(world).strew(DepthsProps.Kind.STUB, spot.at, 3.4, radius, 9, spot.dice, 0.8, 2.6)
