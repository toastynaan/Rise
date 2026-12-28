class_name GardenPiece
extends WorldPiece
## The royal garden: hedges in a ring that one runs straight through, two
## kings among the flowers, and an altar that teaches a new school.

const _HEDGES: int = 26
const _RING: float = 8.8


func _init() -> void:
	radius = 10.5
	purpose = Purpose.REWARD


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 9.0, 4.0)
	shape.paint_disc(WorldShape.WORN, spot.at, 2.6, 4.2)
	for n in 4:
		var way: Vector2 = Vector2.from_angle(n * PI * 0.5 - spot.yaw) * 10.0
		shape.paint_line(WorldShape.PATH, spot.at, spot.at + way, 0.8, 2.0)


func build(world: WorldFloor, spot: Spot) -> void:
	var props: KingdomProps = (world as ForgottenKingdom).props
	for n in _HEDGES:
		var angle: float = TAU * n / _HEDGES
		# An opening on each of the four sides.
		if absf(sin(angle * 2.0)) < 0.34:
			continue
		var out: Vector2 = Vector2.from_angle(angle) * _RING
		props.add(KingdomProps.Kind.HEDGE, spot.out(out.x, out.y), spot.yaw - angle + PI * 0.5, spot.dice.randf_range(0.95, 1.2))
	for side: float in [-1.0, 1.0]:
		WatchtowerPiece.add_king(world, spot.out(side * 5.6, 5.6), 6.5, spot.yaw)
		props.add_heap(KingdomProps.Kind.URN, spot.out(side * 5.2, -4.8), 3, 1.0, spot.dice)
		props.add_heap(KingdomProps.Kind.MUSHROOM, spot.out(side * 7.0, 1.5), 3, 1.0, spot.dice)
	world.add_place("school_altar", spot.at, "The Garden Altar", Color(0.62, 0.72, 1.0), spot.yaw)
