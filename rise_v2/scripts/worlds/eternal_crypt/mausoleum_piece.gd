class_name MausoleumPiece
extends CryptPiece
## The house of a dead family: four walls, a pointed roof or a dome, pillars at
## the door, coffins inside. Break a wall, and the roof caves in on whoever is
## inside. Candles stand at the door if there is something to find.

const _HEIGHT: float = 4.8
const _DOOR: float = 3.8
const _PORCH: float = 2.8


func _init() -> void:
	radius = 11.0
	purpose = Purpose.REWARD


func build_here(crypt: EternalCrypt, spot: Spot) -> void:
	var is_round: bool = spot.dice.randf() < 0.4
	var size: Vector2 = Vector2(9.0, 11.0)
	if is_round:
		size = Vector2(9.6, 9.6)
	crypt.mason.material = CryptLook.get_weak_stone()
	crypt.mason.force = 13.0
	var walls: Array[BreakPiece] = crypt.mason.add_house(spot.at, size, _HEIGHT, spot.yaw, 0.0, false, _DOOR)
	crypt.stones.add(crypt.on_ground(spot.at) + Vector3.DOWN * 0.42, Vector3(size.x + 2.6, 1.0, size.y + 2.6), Basis(Vector3.UP, spot.yaw), false)
	if spot.dice.randf() < 0.85:
		_add_roof(crypt, spot, size, walls, is_round)
	_add_porch(crypt, spot, size)
	_furnish(crypt, spot, size)


func _add_roof(crypt: EternalCrypt, spot: Spot, size: Vector2, walls: Array[BreakPiece], is_round: bool) -> void:
	var box: Vector3 = Vector3(size.x + 1.8, 3.8, size.y + 1.8)
	var mesh: ArrayMesh = CryptShapes.get_roof(box)
	if is_round:
		box.y = 5.2
		mesh = CryptShapes.get_dome(box)
	crypt.mason.material = CryptLook.get_roof()
	var roof: BreakPiece = crypt.mason.add_piece(spot.at, box, spot.yaw, _HEIGHT, mesh)
	# NavGrid must see the room under it, not the roof.
	roof.collision_layer = 0
	for wall in walls:
		roof.rest_on(wall)


func _add_porch(crypt: EternalCrypt, spot: Spot, size: Vector2) -> void:
	var pillar: Vector3 = Vector3(1.1, 5.4, 1.1)
	for side: float in [-1.0, 1.0]:
		var is_whole: bool = spot.dice.randf() < 0.75
		crypt.add_tall(CryptShapes.get_pillar(pillar, is_whole), pillar, spot.out(side * (size.x * 0.5 - 0.6), -size.y * 0.5 - _PORCH), spot.yaw, CryptLook.get_weak_stone(), 10.0)
		if gift != Gift.NONE:
			crypt.props.add_candles(spot.out(side * 2.9, -size.y * 0.5 - 1.5), 1.2)
		crypt.props.add(CryptProps.Kind.URN, spot.out(side * (size.x * 0.5 + 1.4), -size.y * 0.5 + spot.dice.randf_range(0.0, 3.0)), 0.0, spot.dice)
		crypt.props.add(CryptProps.Kind.URN, spot.out(side * (size.x * 0.5 + 1.5), spot.dice.randf_range(0.0, 3.0)), 0.0, spot.dice)


func _furnish(crypt: EternalCrypt, spot: Spot, size: Vector2) -> void:
	if gift == Gift.NONE:
		crypt.add_sarcophagus(spot.out(0.0, 1.2), spot.yaw)
	else:
		put_gift(crypt, spot.out(0.0, 0.6), spot.yaw)
	for side: float in [-1.0, 1.0]:
		crypt.props.add(CryptProps.Kind.URN, spot.out(side * (size.x * 0.5 - 1.5), size.y * 0.5 - 1.6), 0.0, spot.dice, 1.2)
		crypt.props.add(CryptProps.Kind.SKULLS, spot.out(side * (size.x * 0.5 - 1.6), size.y * 0.5 - 3.4), spot.yaw + side, spot.dice)
