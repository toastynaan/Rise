class_name KingPiece
extends CryptPiece
## One statue of a king on its plinth, for the side of an avenue. Hit it, and
## it falls the way it was hit and crushes who stands there. Some have lost
## their head, and some fell long ago.

const _FALLEN: float = 0.14
const _HEADLESS: float = 0.18
const _PLINTH: Vector3 = Vector3(4.2, 1.3, 4.2)

## The two on the island are taller, and always whole.
var is_crowned: bool = false


func _init() -> void:
	radius = 3.6
	purpose = Purpose.LANDMARK


func crown() -> KingPiece:
	is_crowned = true
	return self


func shape_ground(_shape: WorldShape, _spot: Spot) -> void:
	pass


func build_here(crypt: EternalCrypt, spot: Spot) -> void:
	var foot: Vector3 = crypt.on_ground(spot.at)
	var turn: Basis = Basis(Vector3.UP, spot.yaw)
	crypt.stones.add(foot + Vector3.UP * _PLINTH.y * 0.3, Vector3(_PLINTH.x, _PLINTH.y * 1.4, _PLINTH.z), turn)
	crypt.stones.add(foot + Vector3.UP * _PLINTH.y * 0.9, Vector3(_PLINTH.x * 1.12, 0.3, _PLINTH.z * 1.12), turn, false)
	var luck: float = spot.dice.randf()
	if luck < _FALLEN and not is_crowned:
		_lie_broken(crypt, spot)
		return
	var tall: float = 1.0
	if is_crowned:
		tall = 1.3
	var mesh: ArrayMesh = KingShapes.get_king(luck < _FALLEN + _HEADLESS and not is_crowned)
	var size: Vector3 = Vector3(2.8, KingShapes.HEIGHT, 2.8) * tall
	crypt.add_tall(mesh, size, spot.at, spot.yaw, CryptLook.get_carved(), 13.0, _PLINTH.y, tall)
	for side: float in [-1.0, 1.0]:
		if spot.dice.randf() < 0.75:
			crypt.props.add_candles(spot.out(side * 1.9, -2.9), 1.15)


## Its feet are still there. The rest lies beside it.
func _lie_broken(crypt: EternalCrypt, spot: Spot) -> void:
	crypt.mason.material = CryptLook.get_carved()
	crypt.mason.force = 9.0
	crypt.mason.add_piece(spot.at, Vector3(2.4, 1.6, 2.2), spot.yaw, _PLINTH.y, CryptShapes.get_pillar(Vector3(2.2, 1.8, 2.2), false))
	crypt.mason.add_piece(spot.out(3.0, 0.8), Vector3(1.9, 1.5, 2.6), spot.yaw + 0.5, -0.2)
	crypt.props.add(CryptProps.Kind.URN, spot.out(-2.8, -2.2), spot.yaw, spot.dice)
	crypt.props.add_candles(spot.out(2.4, -2.6))
