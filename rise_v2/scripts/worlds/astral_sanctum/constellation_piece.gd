class_name ConstellationPiece
extends WorldPiece
## A figure of stars on the ground to run through in one line. See
## Constellation.

## A few figures, one unit wide, in the order in which they are run.
const _FIGURES: Array[Array] = [
	[Vector2(-0.9, 0.5), Vector2(-0.45, 0.15), Vector2(0.0, 0.3), Vector2(0.4, 0.05), Vector2(0.5, -0.5), Vector2(0.95, -0.6), Vector2(0.9, 0.0)],
	[Vector2(-0.9, -0.3), Vector2(-0.5, 0.4), Vector2(0.0, -0.25), Vector2(0.5, 0.45), Vector2(0.9, -0.35)],
	[Vector2(0.0, 0.95), Vector2(-0.6, 0.3), Vector2(-0.5, -0.45), Vector2(0.05, -0.9), Vector2(0.6, -0.4), Vector2(0.55, 0.35)]]


func _init() -> void:
	radius = 8.0
	purpose = Purpose.MOVEMENT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.paint_disc(WorldShape.VEIN, spot.at, 1.0, 5.0)


func build(world: WorldFloor, spot: Spot) -> void:
	var figure: Constellation = Constellation.new()
	var points: Array = _FIGURES[spot.dice.randi_range(0, _FIGURES.size() - 1)]
	for point: Vector2 in points:
		figure.stars.append(spot.out(point.x * radius * 0.85, point.y * radius * 0.85))
	world.put(world.add(figure, "Constellation"), spot.at)
	figure.build(world)
