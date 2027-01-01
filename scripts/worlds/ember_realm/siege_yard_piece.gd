class_name SiegeYardPiece
extends EmberPiece
## The camp of a siege nobody survived: loaded catapults, rows of stakes, heaps
## of powder and a burning watchtower. Everything here is a weapon for whoever
## comes first.

const _ENGINES: int = 3


func _init(holds: Gift = Gift.NONE) -> void:
	radius = 13.0
	purpose = Purpose.FIGHT
	gift = holds


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 10.0, 6.0)
	shape.paint_disc(WorldShape.WORN, spot.out(0.0, -1.0), 6.0, 9.0)


func build(world: WorldFloor, spot: Spot) -> void:
	for n in _ENGINES:
		var at: Vector2 = spot.out((n - 1) * 6.4, 3.0 + 1.8 * absf(n - 1.0))
		world.put(world.add(SiegeEngine.new(), "SiegeEngine"), at, spot.yaw + spot.dice.randf_range(-0.15, 0.15))
	var side: float = 1.0 - 2.0 * spot.dice.randi_range(0, 1)
	var fires: EmberFires = EmberFires.new()
	add_burning_tower(world, spot.out(side * 10.0, -5.0), 2.5, 9.5, fires)
	world.add(fires, "Fires")
	add_gift(world, spot.out(-side * 9.5, -5.0), spot.yaw)
	var stakes: Array[Transform3D] = []
	for n in 6:
		var at: Vector2 = spot.out((n - 2.5) * 3.6, -9.5 + 0.9 * absf(n - 2.5))
		if n == 2 or n == 3:
			# The way in.
			continue
		stakes.append(Transform3D(Basis(Vector3.UP, spot.yaw + (2.5 - n) * 0.10), world.on_ground(at)))
	add_stakes(world, stakes)
	add_kegs(world, _get_heaps(spot))
	add_braziers(world, [spot.out(-3.4, -9.6), spot.out(3.4, -9.6)] as Array[Vector2])


## Heaps next to the engines, and a fuse of kegs that leads to the tower.
func _get_heaps(spot: Spot) -> Array[Vector2]:
	var kegs: Array[Vector2] = []
	for heap: Vector2 in [Vector2(-3.2, 5.8), Vector2(3.3, 6.0), Vector2(8.0, -2.0), Vector2(-8.0, -2.0)]:
		for n in 3:
			var off: Vector2 = Vector2.from_angle(TAU * n / 3.0 + spot.dice.randf()) * 0.75
			kegs.append(spot.out(heap.x + off.x, heap.y + off.y))
	return kegs
