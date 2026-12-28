class_name CrustFieldPiece
extends EmberPiece
## A lake of lava under thin plates of crust, with a rock in its middle that
## holds a gift. The plates drop with whoever stays on them, so the player runs
## over and the swarm falls in.

const _PLATE: float = 2.3
const _ISLE: float = 3.4
const _HOLES: float = 0.14


func _init(holds: Gift = Gift.CHEST) -> void:
	radius = 13.0
	purpose = Purpose.MOVEMENT
	gift = holds


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, radius, 6.0, 0.45)
	shape.dig_disc(spot.at, radius - 1.6)
	shape.fill_disc(spot.at, _ISLE)
	shape.paint_disc(WorldShape.WORN, spot.at, radius + 0.4, radius + 3.0)


func build(world: WorldFloor, spot: Spot) -> void:
	var height: float = world.shape.get_height(spot.at)
	var reach: int = ceili(radius / _PLATE)
	for x in range(-reach, reach + 1):
		for z in range(-reach, reach + 1):
			var off: Vector2 = Vector2(x * _PLATE * 1.54, (z + 0.5 * absi(x % 2)) * _PLATE * 1.79)
			if off.length() < _ISLE + 0.6 or off.length() > radius - 1.2 or spot.dice.randf() < _HOLES:
				continue
			var plate: CrustPlate = CrustPlate.new()
			plate.radius = _PLATE
			world.add(plate, "Crust")
			var at: Vector2 = spot.out(off.x, off.y)
			plate.position = Vector3(at.x, height + 0.03, at.y)
			plate.rotation.y = spot.yaw
	add_gift(world, spot.at, spot.yaw)
	var bowls: Array[Vector2] = []
	for n in 4:
		bowls.append(spot.at + Vector2.from_angle(spot.yaw + PI * 0.25 + PI * 0.5 * n) * (radius + 0.8))
	add_braziers(world, bowls)
