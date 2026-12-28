class_name ObservatoryPiece
extends WorldPiece
## A tower that comes apart upward when its foot breaks, inside what is left
## of a round wall. See RisingTower.

const _WALLS: int = 7


func _init() -> void:
	radius = 10.0
	purpose = Purpose.LANDMARK


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 6.0, 4.0)
	shape.paint_disc(WorldShape.WORN, spot.at, 4.5, 8.0)


func build(world: WorldFloor, spot: Spot) -> void:
	world.put(world.add(RisingTower.new(), "RisingTower"), spot.at, spot.yaw)
	var mason: WorldMason = world.mason
	mason.material = AstralLook.get_marble(1.0, 1.0)
	mason.force = 10.0
	mason.dust_color = AstralLook.DUST
	var jars: Array[Vector2] = []
	for n in _WALLS:
		var angle: float = TAU * (n + 0.5) / _WALLS
		var at: Vector2 = spot.out(cos(angle) * 8.6, sin(angle) * 8.6)
		if spot.dice.randf() < 0.55:
			mason.add_piece(at, Vector3(4.0, spot.dice.randf_range(1.0, 2.8), 1.0), spot.yaw + PI * 0.5 - angle, -0.3)
		else:
			jars.append(at)
			jars.append(at + Vector2(1.1, 0.5).rotated(angle))
	AstralProps.add_jars(world, jars)
