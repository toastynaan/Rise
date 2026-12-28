class_name ObsidianGardenPiece
extends EmberPiece
## A garden of volcanic glass around a gift. Great blades stand in a half
## circle, open to the front, and small ones grow between them. All of it
## breaks, and flies.

const _BLADES: int = 6


func _init(holds: Gift = Gift.SHRINE) -> void:
	radius = 10.0
	purpose = Purpose.REWARD
	gift = holds


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 7.0, 5.0)
	shape.paint_disc(WorldShape.PATH, spot.at, 2.5, 5.0)


func build(world: WorldFloor, spot: Spot) -> void:
	add_gift(world, spot.at, spot.yaw)
	var stone: Material = world.mason.material
	world.mason.material = EmberLook.get_obsidian()
	for n in _BLADES:
		var way: float = PI * (0.08 + 0.84 * n / (_BLADES - 1.0))
		var at: Vector2 = spot.out(cos(way) * 8.4, sin(way) * 8.4)
		var tall: float = spot.dice.randf_range(4.2, 7.5)
		var blade: MeshBlocks = MeshBlocks.new()
		var lean: Vector3 = Vector3(spot.dice.randf_range(-0.5, 0.5), 0.0, spot.dice.randf_range(0.2, 0.9))
		blade.add_drum(Vector3.ZERO, 1.15, 0.05, tall, 5, lean)
		blade.add_drum(Vector3(0.9, 0.0, 0.3), 0.6, 0.03, tall * 0.55, 4, Vector3(0.7, 0.0, 0.1))
		blade.add_drum(Vector3(-0.8, 0.0, -0.2), 0.5, 0.03, tall * 0.42, 4, Vector3(-0.6, 0.0, 0.2))
		world.mason.add_piece(at, Vector3(2.2, tall, 2.0), spot.yaw - way + PI * 0.5, -0.2, blade.make())
	world.mason.material = stone
	var small: Array[Transform3D] = []
	for n in 26:
		var at: Vector2 = spot.at + Vector2.from_angle(spot.dice.randf() * TAU) * spot.dice.randf_range(6.4, radius)
		small.append(place_small(world, at, spot.dice, 0.7, 1.5))
	add_shards(world, small)
