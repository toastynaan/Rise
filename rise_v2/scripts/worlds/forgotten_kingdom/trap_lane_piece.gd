class_name TrapLanePiece
extends WorldPiece
## A lane between two walls with traps in it: spikes, darts, spikes. A chest
## stands at its end. Run through it with the swarm behind you.

const _SIDE: float = 5.25


func _init() -> void:
	radius = 11.0
	purpose = Purpose.FIGHT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level_box(spot.at, Vector2(18.0, 22.0), 3.0, NAN, spot.yaw)
	shape.paint_line(WorldShape.WORN, spot.out(0.0, 9.0), spot.out(0.0, -9.0), 3.4, 5.0)


func build(world: WorldFloor, spot: Spot) -> void:
	var mason: KingdomMason = KingdomMason.new(world, spot)
	var props: KingdomProps = (world as ForgottenKingdom).props
	mason.force = 18.0
	var dart_side: int = 1 - 2 * spot.dice.randi_range(0, 1)
	for side: int in [-1, 1]:
		for n in 4:
			var z: float = (n - 1.5) * 4.5
			# The darts come out of one wall, and the lane is open across from it.
			if n == 1:
				if side == dart_side:
					_add_darts(world, mason, spot, side, z)
				continue
			var foot: KingdomWall = mason.add_wall(side * _SIDE, z, 1, [KingdomShapes.Wall.PLAIN, KingdomShapes.Wall.WINDOW][n % 2])
			if spot.dice.randf() < 0.6:
				mason.add_wall(side * _SIDE, z, 1, KingdomShapes.Wall.TOP_BROKEN, 2.6, KingdomMason.LOW).rest_on(foot)
	add_spikes(world, spot.out(0.0, 5.6), spot.yaw, Vector2(7.5, 4.5))
	add_spikes(world, spot.out(0.0, -7.6), spot.yaw, Vector2(7.5, 4.5))
	world.add_chest(spot.out(0.0, 0.8))
	props.add_heap(KingdomProps.Kind.URN, spot.out(-dart_side * 7.6, -2.0), 5, 1.8, spot.dice)
	props.add_heap(KingdomProps.Kind.CRATE, spot.out(-dart_side * 8.0, 5.0), 4, 1.5, spot.dice)


func _add_darts(world: WorldFloor, mason: KingdomMason, spot: Spot, side: int, z: float) -> void:
	var size: Vector3 = Vector3(4.5, KingdomMason.LOW + 0.8, 1.5)
	var mesh: ArrayMesh = DartWall.make_faces(size)
	mesh.surface_set_material(0, KingdomLook.get_stone())
	var body: MeshBlocks = MeshBlocks.new()
	body.add_box(Vector3(0.0, size.y * 0.5, 0.0), Vector3(size.x, size.y, size.z * 0.9))
	body.add_box(Vector3(0.0, size.y - 0.1, 0.0), Vector3(size.x + 0.2, 0.5, size.z * 1.2))
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, body.make().surface_get_arrays(0))
	mesh.surface_set_material(1, KingdomLook.get_stone())
	var trap: DartWall = DartWall.new()
	trap.plate = Vector2(4.5, 3.0)
	trap.wall_gap = _SIDE - 1.2
	# It shoots along its -Z, away from the wall.
	var turn: float = side * PI * 0.5
	trap.wall = mason.add_part(mesh, size, side * _SIDE, z, turn, -0.4)
	world.put(world.add(trap, "Darts"), spot.out(side * 1.2, z), spot.yaw + turn, 0.0)


static func add_spikes(world: WorldFloor, at: Vector2, yaw: float, plate: Vector2) -> void:
	var trap: SpikePlate = SpikePlate.new()
	trap.plate = plate
	world.put(world.add(trap, "Spikes"), at, yaw, 0.02)
