class_name TombRowPiece
extends CryptPiece
## The yard of the coffin smiths: rows of stone coffins ready for the dead,
## low walls, a half-made king, and piles of urns. Everything in it breaks.

const _LOW_WALL: Vector3 = Vector3(4.6, 2.0, 1.1)


func _init() -> void:
	radius = 11.0
	purpose = Purpose.SCENERY


func build_here(crypt: EternalCrypt, spot: Spot) -> void:
	put_gift(crypt, spot.out(0.0, 4.4), spot.yaw)
	for side: float in [-1.0, 1.0]:
		for n in 3:
			if spot.dice.randf() < 0.85:
				crypt.add_sarcophagus(spot.out(side * 4.6, -6.4 + n * 4.2), spot.yaw + PI * 0.5 + spot.dice.randf_range(-0.12, 0.12))
		_add_low_walls(crypt, spot, side)
		for n in 5:
			crypt.props.add(CryptProps.Kind.URN, spot.out(side * spot.dice.randf_range(6.8, 8.2), -4.0 + n * 2.2), 0.0, spot.dice)
	crypt.add_tall(KingShapes.get_king(true), Vector3(2.0, 6.6, 2.0), spot.out(-6.4, 7.6), spot.yaw + 0.4, CryptLook.get_carved(), 12.0, 0.0, 0.7)
	crypt.add_tall(CryptShapes.get_pillar(Vector3(1.3, 5.0, 1.3)), Vector3(1.3, 5.0, 1.3), spot.out(6.6, 7.4), spot.yaw, CryptLook.get_weak_stone(), 11.0)
	for n in 3:
		crypt.props.add_candles(spot.out((n - 1) * 3.4, -8.6), 1.0)


func _add_low_walls(crypt: EternalCrypt, spot: Spot, side: float) -> void:
	crypt.mason.material = CryptLook.get_weak_stone()
	crypt.mason.force = 11.0
	for n in 3:
		if spot.dice.randf() < 0.72:
			crypt.mason.add_piece(spot.out(side * 9.4, -5.0 + n * 5.0), _LOW_WALL * Vector3(1.0, spot.dice.randf_range(0.6, 1.25), 1.0), spot.yaw + PI * 0.5, -0.2)
