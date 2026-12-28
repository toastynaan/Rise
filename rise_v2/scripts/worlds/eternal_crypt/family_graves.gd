class_name FamilyGraves
extends RefCounted
## Fills the open ground between the plots of the Eternal Crypt with small
## family graves: two rows of stones in front of a piece of fence, one tall
## needle for the head of the family, and now and then a candle. All of it
## breaks at a touch, so a slide through one is a line of flying stone.
##
## Called by CryptCity after all pieces stand.

const _COUNT: int = 34
const _GAP: float = 13.0
const _ROOM: float = 4.0
## Nothing stands this close to a lane or a bridge.
const _LANE_HALF: float = 4.6
const _STEP: float = 1.7
const _KINDS: Array[CryptProps.Kind] = [CryptProps.Kind.STONE, CryptProps.Kind.STONE, CryptProps.Kind.CROSS]


static func build(crypt: EternalCrypt) -> void:
	for at in crypt.scatter(_COUNT, _GAP, _ROOM, _is_off_the_ways):
		# They face the avenue, as everything here does.
		_add(crypt, at, -signf(at.x) * PI * 0.5 + crypt.dice.randf_range(-0.12, 0.12))
		crypt.claim(at, _ROOM)


static func _is_off_the_ways(at: Vector2) -> bool:
	for z: float in EternalCrypt.LANES:
		if absf(at.y - z) < _LANE_HALF:
			return false
	for x: float in EternalCrypt.BRIDGES:
		if absf(absf(at.x) - x) < _LANE_HALF and at.y < 2.0 and at.y > -24.0:
			return false
	return true


static func _add(crypt: EternalCrypt, at: Vector2, yaw: float) -> void:
	var dice: RandomNumberGenerator = crypt.dice
	var spot: WorldPiece.Spot = WorldPiece.Spot.new(at, yaw)
	for row in 2:
		for n in 3:
			# One place in five is still empty.
			if dice.randf() < 0.8:
				crypt.props.add(_KINDS[dice.randi_range(0, _KINDS.size() - 1)], spot.out((n - 1) * _STEP, row * 1.9 - 0.4), yaw, dice)
	crypt.props.add(CryptProps.Kind.NEEDLE, spot.out(0.0, 2.9), yaw, dice, 1.15)
	for side: float in [-1.0, 1.0]:
		crypt.props.add(CryptProps.Kind.FENCE, spot.out(side * 1.5, 3.7), yaw)
	if dice.randf() < 0.35:
		crypt.props.add_candles(spot.out(dice.randf_range(-1.0, 1.0), -1.6), 0.9)
	elif dice.randf() < 0.5:
		crypt.props.add(CryptProps.Kind.URN, spot.out(dice.randf_range(-1.6, 1.6), -1.5), yaw, dice)
