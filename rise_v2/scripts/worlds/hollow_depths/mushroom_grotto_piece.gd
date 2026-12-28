class_name MushroomGrottoPiece
extends WorldPiece
## A grove of giant mushrooms that glow from below. They fall like trees when
## they are hit. Under the largest one stands a chest.

const _CAPS: int = 34


func _init() -> void:
	radius = 13.0
	purpose = Purpose.SECRET


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, radius * 0.8, 4.0)
	shape.paint_disc(WorldShape.WORN, spot.at, radius * 0.5, radius * 0.9)


func build(world: WorldFloor, spot: Spot) -> void:
	var heart: Vector2 = spot.out(0.0, 4.0)
	GiantMushroom.stand(world, heart, spot.dice.randf() * TAU, 11.0)
	world.add_chest(spot.out(0.0, 0.6))
	for n in 6:
		var angle: float = TAU * n / 6.0 + 0.5 + spot.dice.randf_range(-0.2, 0.2)
		# The side that looks to the front stays open.
		if absf(angle_difference(angle, -PI * 0.5)) < 0.55:
			continue
		var out: Vector2 = Vector2.from_angle(angle) * spot.dice.randf_range(6.8, 10.2)
		GiantMushroom.stand(world, spot.out(out.x, out.y), spot.dice.randf() * TAU, spot.dice.randf_range(5.0, 9.0))
	DepthsProps.of(world).strew(DepthsProps.Kind.CAP, spot.at, 2.0, radius, _CAPS, spot.dice, 0.3, 1.0)
	world.add_light(world.on_ground(heart) + Vector3.UP * 5.0, DepthsLook.MINT, 1.6, 15.0)
