class_name GeyserFieldPiece
extends EmberPiece
## A field of geysers. Three of them stand in a row and go off one after the
## other, each throwing towards the next: ride them, and they carry the player
## 24 m through the air. The others stand around and throw straight up.

const _GAP: float = 7.6
## Seconds from one to the next: about as long as the flight between them.
const _STEP: float = 1.45
const _LEAN: float = 5.0


func _init() -> void:
	radius = 10.5
	purpose = Purpose.MOVEMENT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, radius, 6.0)
	shape.paint_disc(WorldShape.VEIN, spot.at, radius * 0.25, radius * 0.9)
	shape.paint_disc(WorldShape.WORN, spot.at, radius * 0.6, radius)


func build(world: WorldFloor, spot: Spot) -> void:
	var way: Vector2 = spot.out(0.0, -1.0) - spot.at
	for n in 3:
		_add(world, spot.out(0.0, _GAP * (1 - n)), -_STEP * n, Vector3(way.x, 0.0, way.y) * _LEAN)
	for n in 4:
		var side: float = 1.0 - 2.0 * (n % 2)
		var at: Vector2 = spot.out(side * spot.dice.randf_range(5.6, 8.0), spot.dice.randf_range(-2.5, 2.5) + 6.0 * floorf(n * 0.5) - 3.0)
		_add(world, at, spot.dice.randf_range(-4.0, 1.0), Vector3.ZERO)
	var stones: Array[Transform3D] = []
	for n in 12:
		var at: Vector2 = spot.at + Vector2.from_angle(spot.dice.randf() * TAU) * radius * spot.dice.randf_range(0.82, 1.05)
		stones.append(place_small(world, at, spot.dice, 0.7, 1.3))
	add_shards(world, stones)


func _add(world: WorldFloor, at: Vector2, offset: float, lean: Vector3) -> void:
	var geyser: Geyser = Geyser.new()
	geyser.offset = offset
	geyser.lean = lean
	world.put(world.add(geyser, "Geyser"), at)
