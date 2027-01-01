class_name CatacombPiece
extends CryptPiece
## Narrow lanes between walls full of graves. Some walls are only bones: those
## burst at a slide, so a fast player makes their own way. What it holds lies
## in the middle, and arches over the lanes fall when a wall goes.

const _LENGTH: float = 4.4
const _PIECES: int = 5
const _LANE: float = 5.6
const _WALLS: int = 4
const _SIZE: Vector3 = Vector3(1.5, 4.3, 4.4)
const _BONES: float = 0.38
const _OPEN: float = 0.17


func _init() -> void:
	radius = 13.0
	purpose = Purpose.SECRET


func build_here(crypt: EternalCrypt, spot: Spot) -> void:
	var gift_lane: int = spot.dice.randi_range(0, _WALLS - 2)
	for wall in _WALLS:
		var x: float = (wall - (_WALLS - 1) * 0.5) * _LANE
		var open: int = spot.dice.randi_range(1, _PIECES - 2)
		for n in _PIECES:
			if n == open or spot.dice.randf() < _OPEN:
				crypt.props.add(CryptProps.Kind.SKULLS, spot.out(x, _get_z(n)), spot.yaw, spot.dice)
				continue
			_add_wall(crypt, spot, x, _get_z(n))
	for lane in _WALLS - 1:
		_furnish_lane(crypt, spot, (lane - (_WALLS - 2) * 0.5) * _LANE, lane == gift_lane)


func _get_z(n: int) -> float:
	return (n - (_PIECES - 1) * 0.5) * _LENGTH


func _add_wall(crypt: EternalCrypt, spot: Spot, x: float, z: float) -> void:
	# The meshes are long along x, so they are turned by a quarter.
	var size: Vector3 = Vector3(_SIZE.z, _SIZE.y, _SIZE.x)
	var yaw: float = spot.yaw + PI * 0.5
	if spot.dice.randf() < _BONES:
		crypt.mason.material = CryptLook.get_bone()
		crypt.mason.force = 7.0
		crypt.mason.add_piece(spot.out(x, z), size * Vector3(1.0, 0.82, 1.0), yaw, -0.1, OssuaryShapes.get_wall(size * Vector3(1.0, 0.82, 1.0))).dust_color = CryptLook.BONE_DUST
		return
	crypt.mason.material = CryptLook.get_weak_stone()
	crypt.mason.force = 13.0
	crypt.mason.add_piece(spot.out(x, z), size, yaw, -0.2, get_niches(size))


func _furnish_lane(crypt: EternalCrypt, spot: Spot, x: float, has_gift: bool) -> void:
	if has_gift:
		put_gift(crypt, spot.out(x, 0.0), spot.yaw)
	crypt.props.add_candles(spot.out(x + 1.6, -_PIECES * _LENGTH * 0.5 - 0.6), 1.1)
	for n in 4:
		var side: float = [-1.0, 1.0][n % 2]
		var kind: CryptProps.Kind = [CryptProps.Kind.SKULLS, CryptProps.Kind.URN, CryptProps.Kind.BONES][spot.dice.randi_range(0, 2)]
		crypt.props.add(kind, spot.out(x + side * 1.5, -8.0 + n * 5.4 + spot.dice.randf()), spot.yaw + side * PI * 0.5, spot.dice)
	for z: float in [-6.6, 6.6]:
		if spot.dice.randf() < 0.7:
			PortalPiece.add_portal(crypt, spot.out(x, z), _LANE - 1.5, 6.4, spot.yaw, 0.75, 0.8)


## A wall with two rows of deep niches on both sides.
static func get_niches(size: Vector3) -> ArrayMesh:
	return CryptShapes.get_made("niches %s" % size, func(blocks: TombBlocks) -> void:
		blocks.add_box(Vector3(0.0, size.y * 0.5, 0.0), Vector3(size.x * 0.99, size.y, size.z * 0.36))
		for row in 3:
			blocks.add_box(Vector3(0.0, size.y * (0.06 + row * 0.43), 0.0), Vector3(size.x * 0.995, size.y * 0.13, size.z))
		blocks.add_box(Vector3(0.0, size.y * 1.0, 0.0), Vector3(size.x, 0.25, size.z * 1.15))
		for n in 4:
			blocks.add_box(Vector3((n - 1.5) * size.x * 0.32, size.y * 0.5, 0.0), Vector3(size.x * 0.07, size.y * 0.98, size.z * 0.98))
		for n in 3:
			for side: float in [-1.0, 1.0]:
				blocks.add_box(Vector3((n - 1.0) * size.x * 0.32, size.y * (0.17 + 0.43 * float((n + 1) % 2)), side * size.z * 0.30), Vector3(size.x * 0.2, size.y * 0.09, size.z * 0.22)))
