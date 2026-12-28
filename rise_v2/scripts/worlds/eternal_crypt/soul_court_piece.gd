class_name SoulCourtPiece
extends CryptPiece
## A round court with a soul lantern in its middle, and coffins around it that
## look at it. The best place of the crypt for a fight: let the lantern raise
## them, then break it. With an altar as its gift, the lantern stands aside.

const _COFFINS: int = 8
const _COFFIN_AT: float = 6.4
const _PILLAR_AT: float = 9.8
const _PILLAR: Vector3 = Vector3(1.4, 6.2, 1.4)


func _init() -> void:
	radius = 12.0
	purpose = Purpose.FIGHT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	super(shape, spot)
	shape.paint_disc(WorldShape.PATH, spot.at, 7.6, 9.0)


func build_here(crypt: EternalCrypt, spot: Spot) -> void:
	if gift == Gift.NONE:
		crypt.add_lantern(spot.at)
	else:
		put_gift(crypt, spot.at, spot.yaw)
	for n in _COFFINS:
		# Two ways through the ring stay open, and some coffins are gone.
		if n % 4 == 0 or spot.dice.randf() < 0.15:
			continue
		var angle: float = TAU * n / _COFFINS
		var out: Vector2 = Vector2(sin(angle), -cos(angle)) * _COFFIN_AT
		crypt.add_sarcophagus(spot.out(out.x, out.y), spot.yaw - angle)
	for n in 6:
		var out: Vector2 = Vector2.from_angle(TAU * (n + 0.5) / 6.0) * _PILLAR_AT
		var is_whole: bool = spot.dice.randf() < 0.6
		crypt.add_tall(CryptShapes.get_pillar(_PILLAR, is_whole), _PILLAR, spot.out(out.x, out.y), spot.yaw, CryptLook.get_weak_stone(), 11.0)
	for n in 10:
		var out: Vector2 = Vector2.from_angle(spot.dice.randf() * TAU) * spot.dice.randf_range(8.0, 11.0)
		crypt.props.add([CryptProps.Kind.URN, CryptProps.Kind.SKULLS][n % 2], spot.out(out.x, out.y), spot.dice.randf() * TAU, spot.dice)
