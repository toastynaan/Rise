class_name FortressPiece
extends EmberPiece
## A burning fortress: walls with towers at the corners, a gate on each side of
## the way through, a high keep, and burnt halls whose roofs fall in. All of it
## comes down. Under the keep lies a chest.
##
## The road runs through it, from the back to the front. Which side the keep
## stands on, what has already fallen and where the powder lies follow the dice.

const _HALF: Vector2 = Vector2(20.0, 18.0)
const _WALL: float = 6.4
const _GATE: float = 7.0
const _BANNER: Color = Color(0.42, 0.055, 0.085)

var _fires: EmberFires


func _init() -> void:
	radius = 25.0
	purpose = Purpose.LANDMARK


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level_box(spot.at, _HALF * 2.0 + Vector2.ONE * 5.0, 8.0, 3.0, -spot.yaw)
	shape.paint_line(WorldShape.PATH, spot.out(0.0, _HALF.y + 5.0), spot.out(0.0, -_HALF.y - 5.0), 2.4, 4.6)
	shape.paint_disc(WorldShape.PATH, spot.at, 7.0, 10.0)


func build(world: WorldFloor, spot: Spot) -> void:
	_fires = EmberFires.new()
	var side: float = 1.0 - 2.0 * spot.dice.randi_range(0, 1)
	_add_walls(world, spot)
	_add_keep(world, spot, side)
	_add_halls(world, spot, side)
	_add_yard(world, spot, side)
	world.add(_fires, "Fires")
	world.add_light(world.on_ground(spot.out(side * 6.0, 0.0)) + Vector3.UP * 7.0, EmberLook.EMBER, 1.6, 20.0)
	world.add_light(world.on_ground(spot.out(-side * 10.0, 4.0)) + Vector3.UP * 6.0, EmberLook.EMBER, 1.4, 16.0)


func _add_walls(world: WorldFloor, spot: Spot) -> void:
	var mason: WorldMason = world.mason
	var x: float = _HALF.x
	var z: float = _HALF.y
	for end: float in [-1.0, 1.0]:
		var gate: float = _GATE * 0.5 + 1.6
		var walls: Array[BreakPiece] = mason.add_wall(spot.out(-x, end * z), spot.out(-gate, end * z), _WALL, 1.6, 0.16)
		walls.append_array(mason.add_wall(spot.out(gate, end * z), spot.out(x, end * z), _WALL, 1.6, 0.16))
		mason.add_arch(spot.out(0.0, end * z), _GATE, 10.5, spot.yaw, 2.6)
		for side: float in [-1.0, 1.0]:
			var at: Vector2 = spot.out(side * (gate + 2.0), end * (z + 0.95))
			var wall: BreakPiece = find_near(walls, at)
			_add_banner(world, at, spot.yaw, wall)
			_fires.light(world.on_ground(at) + Vector3(0.0, _WALL - 0.4, 0.0), 3.2, 3.4, wall)
	for side: float in [-1.0, 1.0]:
		mason.add_wall(spot.out(side * x, -z), spot.out(side * x, z), _WALL, 1.6, 0.30)
		for end: float in [-1.0, 1.0]:
			add_burning_tower(world, spot.out(side * x, end * z), 3.3, spot.dice.randf_range(11.0, 14.5), _fires)


## The highest tower. When it comes down, its chest can be reached.
func _add_keep(world: WorldFloor, spot: Spot, side: float) -> void:
	var at: Vector2 = spot.out(side * 13.2, -9.5)
	add_burning_tower(world, at, 4.6, 21.0, _fires)
	world.add_chest(at)


func _add_halls(world: WorldFloor, spot: Spot, side: float) -> void:
	for hall: Array in [[-side * 12.5, -8.5, Vector2(9.0, 11.0), 0.5 * PI * side], [side * 12.5, 8.5, Vector2(9.0, 9.0), -0.5 * PI * side]]:
		var at: Vector2 = spot.out(hall[0], hall[1])
		var walls: Array[BreakPiece] = world.mason.add_house(at, hall[2], 4.6, spot.yaw + float(hall[3]), 0.22)
		var beams: Array[BreakPiece] = _add_beams(world, at, hall[2], spot.yaw + float(hall[3]), walls)
		var foot: Vector3 = world.on_ground(at)
		for n in 3:
			var out: Vector2 = Vector2(spot.dice.randf_range(-3.0, 3.0), spot.dice.randf_range(-3.0, 3.0))
			_fires.light(foot + Vector3(out.x, 4.6, out.y), spot.dice.randf_range(2.4, 3.6), spot.dice.randf_range(3.0, 5.0), beams[n])


## Burning beams lie over a hall. Each falls when a wall goes.
func _add_beams(world: WorldFloor, at: Vector2, size: Vector2, yaw: float, walls: Array[BreakPiece]) -> Array[BreakPiece]:
	var beams: Array[BreakPiece] = []
	var here: Spot = Spot.new(at, yaw)
	var stone: Material = world.mason.material
	world.mason.material = EmberLook.get_wood()
	for n in 4:
		var beam: BreakPiece = world.mason.add_piece(here.out(0.0, (n - 1.5) * size.y * 0.26), Vector3(size.x + 1.0, 0.55, 0.55), yaw, 4.5)
		# The swarm must see the room below, not the beam.
		beam.collision_layer = 0
		for wall in walls:
			beam.rest_on(wall)
		beams.append(beam)
	world.mason.material = stone
	return beams


func _add_yard(world: WorldFloor, spot: Spot, side: float) -> void:
	add_kegs(world, _get_kegs(spot, side))
	var bowls: Array[Vector2] = []
	for end: float in [-1.0, 1.0]:
		for edge: float in [-1.0, 1.0]:
			bowls.append(spot.out(edge * 5.0, end * (_HALF.y + 3.2)))
			bowls.append(spot.out(edge * 6.2, end * 6.0))
	add_braziers(world, bowls)
	var stakes: Array[Transform3D] = []
	for n in 6:
		var at: Vector2 = spot.out(-side * (6.5 + 2.4 * (n % 3)), 9.0 + 3.0 * floorf(n / 3.0))
		stakes.append(Transform3D(Basis(Vector3.UP, spot.yaw + spot.dice.randf_range(-0.3, 0.3)), world.on_ground(at)))
	add_stakes(world, stakes)
	world.put(world.add(SiegeEngine.new(), "SiegeEngine"), spot.out(-side * 8.0, 2.6), spot.yaw + PI * spot.dice.randi_range(0, 1))


## Powder at the foot of the keep, of a wall and of a hall.
func _get_kegs(spot: Spot, side: float) -> Array[Vector2]:
	var kegs: Array[Vector2] = []
	for heap: Array in [[side * 8.2, -6.6, 4], [side * 17.4, 1.5, 3], [-side * 17.2, 8.0, 4], [side * 6.6, -14.6, 3]]:
		for n in int(heap[2]):
			var off: Vector2 = Vector2.from_angle(TAU * n / float(heap[2]) + spot.dice.randf()) * 0.85
			kegs.append(spot.out(float(heap[0]) + off.x, float(heap[1]) + off.y))
	return kegs


## It hangs on a wall and is gone when the wall is.
func _add_banner(world: WorldFloor, at: Vector2, yaw: float, wall: BreakPiece) -> void:
	var banner: MeshInstance3D = world.add_mesh(EmberShapes.get_banner(), ForestLook.get_flat(_BANNER), world.on_ground(at) + Vector3.UP * (_WALL - 0.2), Vector3(0.0, yaw, 0.0), false)
	banner.scale = Vector3(1.9, 4.4, 1.0)
	wall.broken.connect(banner.hide)
