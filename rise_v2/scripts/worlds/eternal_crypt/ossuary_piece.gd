class_name OssuaryPiece
extends CryptPiece
## A bowl full of bones. It is made to be slid through: down one side and up
## the other, through heaps that burst. The ribs of something huge stand over
## it, or a ring of skull pillars.

const _DEPTH: float = 2.3
const _FLOOR: float = 3.0
const _SLOPE: float = 7.6
const _RIB_HEIGHT: float = 8.5


func _init() -> void:
	radius = 13.0
	purpose = Purpose.MOVEMENT


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	var rim: float = maxf(shape.get_height(spot.at), CryptLand.LOWEST + _DEPTH)
	shape.level(spot.at, radius * 0.86, radius * 0.4, rim)
	shape.level(spot.at, _FLOOR, _SLOPE, rim - _DEPTH)


func build_here(crypt: EternalCrypt, spot: Spot) -> void:
	if spot.dice.randf() < 0.6:
		_add_ribs(crypt, spot)
	else:
		_add_pillars(crypt, spot)
	put_gift(crypt, spot.at, spot.yaw)
	var heaps: int = 26
	for n in heaps:
		var out: Vector2 = Vector2.from_angle(n * 2.4) * lerpf(3.4, 11.0, sqrt(float(n) / heaps))
		# The way along the middle has no heaps at a gift.
		if gift != Gift.NONE and out.length() < 7.5:
			continue
		var kind: CryptProps.Kind = [CryptProps.Kind.SKULLS, CryptProps.Kind.BONES][spot.dice.randi_range(0, 1)]
		crypt.props.add(kind, spot.out(out.x, out.y), spot.dice.randf() * TAU, spot.dice, 1.15)
	for side: float in [-1.0, 1.0]:
		crypt.props.add_candles(spot.out(side * 3.2, -radius * 0.88), 1.2)


## Ribs on both sides of the long way through, taller in the middle.
func _add_ribs(crypt: EternalCrypt, spot: Spot) -> void:
	for n in 4:
		var z: float = (n - 1.5) * 5.0
		var tall: float = _RIB_HEIGHT * (1.0 - 0.06 * z * z / 9.0)
		for side: float in [-1.0, 1.0]:
			if spot.dice.randf() < 0.12:
				continue
			var size: Vector3 = Vector3(1.3, tall, 1.3)
			crypt.add_tall(get_rib(), size, spot.out(side * 8.0, z), spot.yaw + PI * 0.5 - side * PI * 0.5, CryptLook.get_bone(), 10.0, -0.3, tall / _RIB_HEIGHT)


func _add_pillars(crypt: EternalCrypt, spot: Spot) -> void:
	var size: Vector3 = Vector3(1.7, 6.4, 1.7)
	for n in 6:
		var out: Vector2 = Vector2.from_angle(TAU * (n + 0.5) / 6.0) * 10.2
		crypt.add_tall(OssuaryShapes.get_pillar(size), size, spot.out(out.x, out.y), spot.yaw + PI, CryptLook.get_bone(), 10.0)


## One rib that bends to -X at its top.
static func get_rib() -> ArrayMesh:
	return CryptShapes.get_made("rib", func(blocks: TombBlocks) -> void:
		blocks.add_curve([Vector3(-0.9, -0.6, 0.0), Vector3(0.2, 1.6, 0.0), Vector3(0.65, 3.8, 0.0), Vector3(0.1, 5.9, 0.0), Vector3(-1.5, 7.6, 0.0), Vector3(-3.7, 8.5, 0.0)] as Array[Vector3], [0.62, 0.55, 0.50, 0.42, 0.30, 0.07] as Array[float], 6))
