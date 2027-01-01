class_name ChapelPiece
extends CryptPiece
## A roofless chapel full of candles: a tall pointed front, slim arches over
## the way in, and three high windows behind what it holds. The warmest place
## of the crypt, and one that can be seen from afar.

const _FRONT_WIDTH: float = 6.4
const _FRONT_HEIGHT: float = 15.5
const _APSE: float = 8.8
const _HEART_Z: float = 3.4


func _init() -> void:
	radius = 13.0
	purpose = Purpose.REWARD


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	super(shape, spot)
	shape.paint_line(WorldShape.PATH, spot.out(0.0, -13.0), spot.out(0.0, 0.0), 1.8, 3.2)
	shape.paint_disc(WorldShape.PATH, spot.out(0.0, _HEART_Z), 4.6, 6.0)


func build_here(crypt: EternalCrypt, spot: Spot) -> void:
	PortalPiece.add_portal(crypt, spot.out(0.0, -10.2), _FRONT_WIDTH, _FRONT_HEIGHT, spot.yaw, 2.8, 1.8)
	PortalPiece.add_portal(crypt, spot.out(0.0, -6.2), _FRONT_WIDTH + 1.6, 10.5, spot.yaw, 1.2, 1.1)
	_add_windows(crypt, spot)
	put_gift(crypt, spot.out(0.0, _HEART_Z), spot.yaw)
	for side: float in [-1.0, 1.0]:
		var wall: Vector3 = Vector3(4.4, 6.6, 1.3)
		crypt.mason.material = CryptLook.get_weak_stone()
		crypt.mason.force = 13.0
		crypt.mason.add_piece(spot.out(side * 8.2, -9.9), wall, spot.yaw, -0.2, CryptShapes.get_window_wall(wall))
		for n in 3:
			crypt.props.add_candles(spot.out(side * (4.2 + 0.7 * n), -8.4 + n * 2.6), spot.dice.randf_range(1.0, 1.4))
		crypt.props.add_candles(spot.out(side * 2.6, -12.6), 1.3)
		crypt.props.add(CryptProps.Kind.URN, spot.out(side * 7.4, -7.2), 0.0, spot.dice)
		crypt.props.add(CryptProps.Kind.CROSS, spot.out(side * 10.6, -5.5 + spot.dice.randf() * 3.0), spot.yaw, spot.dice, 1.2)


## High windows in a half circle around the heart. One may be gone.
func _add_windows(crypt: EternalCrypt, spot: Spot) -> void:
	var size: Vector3 = Vector3(6.2, 10.0, 1.3)
	var gone: int = spot.dice.randi_range(0, 4)
	for n in 5:
		var angle: float = (n - 2) * 0.72
		if n == gone:
			continue
		var out: Vector2 = Vector2(sin(angle), cos(angle)) * _APSE
		var tall: Vector3 = size * Vector3(1.0, 1.0 - 0.13 * absf(n - 2.0), 1.0)
		crypt.mason.material = CryptLook.get_weak_stone()
		crypt.mason.force = 13.0
		crypt.mason.add_piece(spot.out(out.x, _HEART_Z + out.y), tall, spot.yaw + angle, -0.2, CryptShapes.get_window_wall(tall))
