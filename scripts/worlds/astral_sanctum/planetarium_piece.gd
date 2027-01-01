class_name PlanetariumPiece
extends WorldPiece
## Planets that turn around a pillar on a floor of marble. Break the pillar and
## they roll away over the swarm. See Planetarium.


func _init() -> void:
	radius = 11.0
	purpose = Purpose.FIGHT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 9.0, 3.0)
	shape.paint_disc(WorldShape.WORN, spot.at, 8.5, 11.0)


func build(world: WorldFloor, spot: Spot) -> void:
	world.put(world.add(Planetarium.new(), "Planetarium"), spot.at, spot.yaw)
	var lamps: Array[Vector2] = []
	for n in 6:
		var angle: float = TAU * (n + 0.5) / 6.0
		lamps.append(spot.out(cos(angle) * 10.4, sin(angle) * 10.4))
	AstralProps.add_lamps(world, lamps)
	for out: float in [4.6, 6.8, 8.8]:
		world.add_mesh(AstralShapes.make_band(out, 0.16, 0.05, 48), AstralLook.get_gold(), world.on_ground(spot.at) + Vector3.UP * 0.02, Vector3(PI * 0.5, 0.0, 0.0), false)
