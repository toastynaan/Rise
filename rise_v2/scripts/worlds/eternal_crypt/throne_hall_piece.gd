class_name ThroneHallPiece
extends CryptPiece
## The hall of a dead king: a nave of tall pillars under pointed arches, a
## raised end where he sits, and his gold before him. Take it, and his court
## climbs out of the floor. Pillars, arches, walls and the king all come down.

const _HALF_WIDTH: float = 10.2
const _LENGTH: float = 24.0
const _NAVE: float = 5.6
const _PILLAR: Vector3 = Vector3(1.6, 8.0, 1.6)
const _WALL: Vector3 = Vector3(4.6, 7.2, 1.3)
const _ROWS: Array[float] = [-9.0, -4.0, 1.0]
const _DAIS: float = 1.0


func _init() -> void:
	radius = 13.0
	purpose = Purpose.FIGHT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	super(shape, spot)
	shape.level_box(spot.out(0.0, 10.4), Vector2(12.0, 5.0), 3.2, shape.get_height(spot.at) + _DAIS, -spot.yaw)
	shape.paint_line(WorldShape.PATH, spot.out(0.0, -13.0), spot.out(0.0, 6.0), 1.6, 2.6)


func build_here(crypt: EternalCrypt, spot: Spot) -> void:
	_add_nave(crypt, spot)
	_add_walls(crypt, spot)
	crypt.add_tall(KingShapes.get_seated(), Vector3(2.8, 6.4, 2.4), spot.out(0.0, 10.6), spot.yaw, CryptLook.get_carved(), 16.0)
	var hoard: Node3D = put_gift(crypt, spot.out(0.0, 4.6), spot.yaw)
	if hoard is CursedHoard:
		for row in _ROWS:
			for side: float in [-1.0, 1.0]:
				(hoard as CursedHoard).graves.append(crypt.on_ground(spot.out(side * 7.8, row + 2.5)))
				(hoard as CursedHoard).graves.append(crypt.on_ground(spot.out(side * 3.0, row - 1.0)))
	for side: float in [-1.0, 1.0]:
		crypt.add_tall(KingShapes.get_king(), Vector3(1.7, 5.7, 1.7), spot.out(side * 8.6, -13.2), spot.yaw, CryptLook.get_carved(), 12.0, 0.0, 0.6)
		for z: float in [-11.6, -6.5, -1.5, 7.4]:
			crypt.props.add_candles(spot.out(side * 3.6, z), 1.1)
		for n in 4:
			crypt.props.add(CryptProps.Kind.URN, spot.out(side * spot.dice.randf_range(8.0, 9.0), -8.0 + n * 4.4), 0.0, spot.dice, 1.1)


func _add_nave(crypt: EternalCrypt, spot: Spot) -> void:
	for row in _ROWS:
		var feet: Array[TombColumn] = []
		for side: float in [-1.0, 1.0]:
			feet.append(crypt.add_tall(CryptShapes.get_pillar(_PILLAR), _PILLAR, spot.out(side * _NAVE, row), spot.yaw, CryptLook.get_weak_stone(), 13.0))
		if spot.dice.randf() < 0.2:
			continue
		var size: Vector3 = Vector3(_NAVE * 2.0 + 1.6, 5.6, 1.4)
		crypt.mason.material = CryptLook.get_roof()
		var arch: BreakPiece = crypt.mason.add_piece(spot.out(0.0, row), size, spot.yaw, _PILLAR.y, PortalPiece.get_top(size, 1.6))
		arch.collision_layer = 0
		for foot in feet:
			arch.rest_on(foot)


func _add_walls(crypt: EternalCrypt, spot: Spot) -> void:
	crypt.mason.material = CryptLook.get_weak_stone()
	crypt.mason.force = 14.0
	var windows: ArrayMesh = CryptShapes.get_window_wall(_WALL)
	for side: float in [-1.0, 1.0]:
		for n in 5:
			if spot.dice.randf() < 0.22:
				crypt.props.add(CryptProps.Kind.BONES, spot.out(side * _HALF_WIDTH, -9.4 + n * 4.8), 0.0, spot.dice)
				continue
			crypt.mason.add_piece(spot.out(side * _HALF_WIDTH, -9.4 + n * 4.8), _WALL, spot.yaw + PI * 0.5, -0.2, windows)
	var back: Vector3 = Vector3(6.8, 10.5, 1.4)
	for n in 3:
		var size: Vector3 = back * Vector3(1.0, 1.0 - 0.28 * absf(n - 1.0), 1.0)
		crypt.mason.add_piece(spot.out((n - 1) * 6.8, 13.0), size, spot.yaw, -0.2, CryptShapes.get_window_wall(size))
