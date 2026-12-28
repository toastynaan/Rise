class_name GiantForgePiece
extends EmberPiece
## The forge of a giant. A sword as long as a house lies red hot on its anvil,
## between two smoking chimneys that can be brought down. The forge of this
## floor stands before it.

const _HEAT: Color = Color(1.0, 0.44, 0.12)
const _FORGE: Color = Color(1.0, 0.62, 0.30)


func _init() -> void:
	radius = 13.0
	purpose = Purpose.REWARD


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 10.0, 6.0)
	shape.paint_disc(WorldShape.PATH, spot.out(0.0, -3.0), 5.0, 8.0)
	shape.paint_disc(WorldShape.VEIN, spot.out(0.0, 5.0), 3.0, 6.0)


func build(world: WorldFloor, spot: Spot) -> void:
	world.add_place("forge", spot.out(0.0, -3.5), "Forge of the Giant", _FORGE, spot.yaw + PI)
	var anvil_at: Vector2 = spot.out(0.0, 4.0)
	_add_anvil(world, anvil_at, spot.yaw)
	_add_sword(world, anvil_at, spot.yaw + spot.dice.randf_range(-0.25, 0.25))
	var fires: EmberFires = EmberFires.new()
	for side: float in [-1.0, 1.0]:
		add_burning_tower(world, spot.out(side * 9.4, 6.0), 2.3, spot.dice.randf_range(10.0, 13.0), fires)
		world.mason.add_wall(spot.out(side * 7.0, 9.6), spot.out(side * 2.5, 10.8), 4.4, 1.4, 0.4)
	world.add(fires, "Fires")
	world.add_light(world.on_ground(spot.out(0.0, 1.0)) + Vector3.UP * 5.0, _HEAT, 1.8, 16.0)
	add_kegs(world, [spot.out(-5.6, 7.4), spot.out(-6.6, 6.6), spot.out(-5.0, 8.4), spot.out(5.8, 7.6), spot.out(6.6, 6.8)] as Array[Vector2])
	add_braziers(world, [spot.out(-4.5, -7.5), spot.out(4.5, -7.5), spot.out(-9.0, -1.0), spot.out(9.0, -1.0)] as Array[Vector2])


## It never breaks. Enemies walk around it.
func _add_anvil(world: WorldFloor, at: Vector2, yaw: float) -> void:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_box(Vector3(0.0, 0.5, 0.0), Vector3(4.6, 1.2, 3.0))
	blocks.add_box(Vector3(0.0, 1.5, 0.0), Vector3(2.8, 1.2, 1.9))
	blocks.add_box(Vector3(0.0, 2.75, 0.0), Vector3(5.6, 1.4, 2.7))
	blocks.add_limb(Vector3(2.7, 2.8, 0.0), Vector3(5.4, 3.3, 0.0), 0.85, 0.12, 6)
	world.add_mesh(blocks.make(), EmberLook.get_iron(), world.on_ground(at), Vector3(0.0, yaw, 0.0))
	world.add_blocker(at, Vector3(5.8, 3.4, 2.9), yaw)


## The blade cools towards the grip.
func _add_sword(world: WorldFloor, at: Vector2, yaw: float) -> void:
	var foot: Vector3 = world.on_ground(at) + Vector3.UP * 3.62
	var turn: Vector3 = Vector3(0.0, yaw + 0.5, 0.06)
	var blade: MeshBlocks = MeshBlocks.new()
	blade.add_box(Vector3(-1.2, 0.0, 0.0), Vector3(7.4, 0.26, 1.15))
	blade.add_limb(Vector3(-4.9, 0.0, 0.0), Vector3(-6.4, 0.0, 0.0), 0.55, 0.05, 4)
	world.add_mesh(blade.make(), WorldLook.make_glow(_HEAT, 1.7), foot, turn, false)
	var grip: MeshBlocks = MeshBlocks.new()
	grip.add_box(Vector3(2.75, 0.0, 0.0), Vector3(0.6, 0.6, 3.0))
	grip.add_limb(Vector3(3.0, 0.0, 0.0), Vector3(5.6, 0.0, 0.0), 0.24, 0.24, 6)
	grip.add_drum(Vector3(5.7, -0.35, 0.0), 0.5, 0.5, 0.7, 6)
	world.add_mesh(grip.make(), EmberLook.get_iron(), foot, turn, false)
