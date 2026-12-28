class_name SealedTombPiece
extends CryptPiece
## A strong tomb behind a red seal. Blood opens it, or a key. Only a build near
## its end can break its walls. Two chests' worth of treasure lies inside.

const _SIZE: Vector2 = Vector2(13.5, 12.0)
const _HEIGHT: float = 4.9
const _DOOR: float = 6.0
const _SEAL: Color = Color(0.85, 0.07, 0.10)


func _init() -> void:
	radius = 11.0
	purpose = Purpose.SECRET


func build_here(crypt: EternalCrypt, spot: Spot) -> void:
	crypt.mason.material = CryptLook.get_stone()
	crypt.mason.force = 40.0
	var walls: Array[BreakPiece] = crypt.mason.add_house(spot.at, _SIZE, _HEIGHT, spot.yaw, 0.0, false, _DOOR)
	var box: Vector3 = Vector3(_SIZE.x + 1.8, 4.6, _SIZE.y + 1.8)
	crypt.mason.material = CryptLook.get_roof()
	var roof: BreakPiece = crypt.mason.add_piece(spot.at, box, spot.yaw, _HEIGHT, CryptShapes.get_roof(box))
	roof.collision_layer = 0
	for wall in walls:
		roof.rest_on(wall)
	var gate: SealGate = crypt.add_gate("seal_gate", spot.out(0.0, -_SIZE.y * 0.5), "Blood Seal", Schools.School.BLOOD, spot.yaw) as SealGate
	gate.color = _SEAL
	put_gift(crypt, spot.out(-1.8, 2.4), spot.yaw)
	crypt.add_sarcophagus(spot.out(3.4, 2.2), spot.yaw)
	for n in 6:
		crypt.props.add(CryptProps.Kind.URN, spot.out(-5.0 + n * 2.0, 4.6), 0.0, spot.dice, 1.1)
	for side: float in [-1.0, 1.0]:
		crypt.add_tall(KingShapes.get_king(), Vector3(1.6, 5.2, 1.6), spot.out(side * 5.4, -_SIZE.y * 0.5 - 2.6), spot.yaw, CryptLook.get_carved(), 12.0, 0.0, 0.55)
		crypt.props.add_candles(spot.out(side * 3.7, -_SIZE.y * 0.5 - 1.6), 1.2)
