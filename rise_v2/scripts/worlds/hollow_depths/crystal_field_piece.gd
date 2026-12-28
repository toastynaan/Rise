class_name CrystalFieldPiece
extends WorldPiece
## A field of violet crystals that set each other off. Lure the swarm in, hit
## one, and run. How they stand differs: a ring, a row, or a heap. In the middle
## of a ring a mint bud gets you out.

const _SHARDS: int = 26
const _SPACE: float = 5.4


func _init() -> void:
	radius = 11.0
	purpose = Purpose.FIGHT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, radius * 0.85, 3.0)
	shape.paint_disc(WorldShape.VEIN, spot.at, radius * 0.35, radius * 0.95)


func build(world: WorldFloor, spot: Spot) -> void:
	for at in _deal_places(spot):
		BurstCrystal.stand(world, spot.out(at.x, at.y), spot.dice.randf() * TAU, spot.dice.randf_range(0.8, 1.25))
	DepthsProps.of(world).strew(DepthsProps.Kind.SHARD, spot.at, 2.6, radius, _SHARDS, spot.dice, 0.6, 1.6)


func _deal_places(spot: Spot) -> PackedVector2Array:
	var places: PackedVector2Array = PackedVector2Array()
	match spot.dice.randi_range(0, 2):
		0:
			for n in 7:
				# One is missing: the way in.
				if n > 0:
					places.append(Vector2.from_angle(TAU * n / 7.0 - PI * 0.5) * radius * 0.74)
		1:
			for n in 4:
				places.append(Vector2((n - 1.5) * _SPACE, 2.4 * sin(n * 1.9) - 2.6))
				if n < 3:
					places.append(Vector2((n - 1.0) * _SPACE, 2.4 * sin(n * 1.3) + 3.2))
		_:
			places.append(Vector2.ZERO)
			for n in 5:
				places.append(Vector2.from_angle(TAU * n / 5.0 + 0.4) * spot.dice.randf_range(4.8, 7.6))
	return places
