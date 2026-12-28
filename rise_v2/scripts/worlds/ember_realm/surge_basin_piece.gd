class_name SurgeBasinPiece
extends EmberPiece
## A shallow bowl of cracked ground that the lava tide floods, with a dry knoll
## in its middle. The gift is on the knoll. The bowl is the best trap in the
## world for a swarm that follows the player.

const _DEPTH: float = 0.75
const _KNOLL: float = 2.8


func _init(holds: Gift = Gift.CHEST) -> void:
	radius = 12.0
	purpose = Purpose.FIGHT
	gift = holds


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	var rim: float = maxf(shape.get_height(spot.at), 1.1)
	shape.level(spot.at, radius, 4.0, rim)
	shape.level(spot.at, radius * 0.60, radius * 0.32, rim - _DEPTH)
	shape.level(spot.at, _KNOLL, 2.2, rim + 0.12)
	shape.paint_disc(WorldShape.VEIN, spot.at, radius * 0.52, radius * 0.86)
	shape.paint_disc(WorldShape.WORN, spot.at, radius * 0.72, radius * 0.95)


func build(world: WorldFloor, spot: Spot) -> void:
	var basin: SurgeBasin = SurgeBasin.new()
	basin.radius = radius * 0.86
	world.put(world.add(basin, "Basin"), spot.at)
	add_gift(world, spot.at, spot.yaw)
	var bowls: Array[Vector2] = []
	for n in 5:
		bowls.append(spot.at + Vector2.from_angle(spot.yaw + TAU * n / 5.0) * (radius - 0.6))
	add_braziers(world, bowls)
	var stones: Array[Transform3D] = []
	for n in 9:
		var at: Vector2 = spot.at + Vector2.from_angle(spot.dice.randf() * TAU) * (radius + spot.dice.randf_range(-0.8, 1.0))
		stones.append(place_small(world, at, spot.dice, 0.8, 1.5))
	add_shards(world, stones)
