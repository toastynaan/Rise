class_name SpirePiece
extends CryptPiece
## A bell tower of the dead, seen from half the map away. Each floor rests on
## the one below. Shoot its foot away, and all of it comes down.

const _WIDTH: float = 5.4
const _FLOOR: float = 4.4
const _TOP: float = 7.0


func _init() -> void:
	radius = 10.0
	purpose = Purpose.LANDMARK


func build_here(crypt: EternalCrypt, spot: Spot) -> void:
	var floors: int = spot.dice.randi_range(3, 5)
	var below: BreakPiece = null
	crypt.mason.force = 14.0
	for n in floors:
		var wide: float = _WIDTH * (1.0 - 0.09 * n)
		var size: Vector3 = Vector3(wide, _FLOOR, wide)
		crypt.mason.material = CryptLook.get_weak_stone()
		var part: BreakPiece = crypt.mason.add_piece(spot.at, size, spot.yaw, n * _FLOOR - 0.3, get_floor_mesh(size))
		if below != null:
			part.rest_on(below)
		below = part
	var top: Vector3 = Vector3(_WIDTH * (1.0 - 0.09 * floors), _TOP, _WIDTH * (1.0 - 0.09 * floors))
	crypt.mason.material = CryptLook.get_roof()
	crypt.mason.add_piece(spot.at, top, spot.yaw, floors * _FLOOR - 0.3, get_top_mesh(top)).rest_on(below)
	_furnish(crypt, spot)


func _furnish(crypt: EternalCrypt, spot: Spot) -> void:
	for n in 4:
		var out: Vector2 = Vector2.from_angle(TAU * (n + 0.5) / 4.0) * 6.4
		if spot.dice.randf() < 0.7:
			crypt.add_sarcophagus(spot.out(out.x, out.y), spot.yaw + TAU * n / 4.0)
	for n in 14:
		var out: Vector2 = Vector2.from_angle(n * 2.4) * spot.dice.randf_range(4.6, 9.6)
		var kind: CryptProps.Kind = [CryptProps.Kind.STONE, CryptProps.Kind.CROSS, CryptProps.Kind.URN, CryptProps.Kind.NEEDLE][spot.dice.randi_range(0, 3)]
		crypt.props.add(kind, spot.out(out.x, out.y), spot.yaw, spot.dice)


## One floor of the tower, with a dark window on each side and buttresses.
static func get_floor_mesh(size: Vector3) -> ArrayMesh:
	return CryptShapes.get_made("spire floor %s" % size, func(blocks: TombBlocks) -> void:
		var wide: float = size.x
		blocks.add_box(Vector3(0.0, size.y * 0.5, 0.0), Vector3(wide * 0.80, size.y, wide * 0.80))
		blocks.add_box(Vector3(0.0, size.y * 0.96, 0.0), Vector3(wide * 1.02, size.y * 0.10, wide * 1.02))
		for side: float in [-1.0, 1.0]:
			for end: float in [-1.0, 1.0]:
				blocks.add_box(Vector3(side * wide * 0.42, size.y * 0.5, end * wide * 0.42), Vector3(wide * 0.17, size.y, wide * 0.17))
		for n in 4:
			var turn: Basis = Basis(Vector3.UP, TAU * n / 4.0)
			for side: float in [-1.0, 1.0]:
				blocks.add_box(turn * Vector3(side * wide * 0.17, size.y * 0.46, wide * 0.43), Vector3(wide * 0.09, size.y * 0.62, wide * 0.08), turn)
				blocks.add_box(turn * Vector3(side * wide * 0.09, size.y * 0.80, wide * 0.43), Vector3(wide * 0.09, size.y * 0.22, wide * 0.08), turn * Basis(Vector3.BACK, side * 0.75))
			blocks.add_box(turn * Vector3(0.0, size.y * 0.14, wide * 0.43), Vector3(wide * 0.46, size.y * 0.06, wide * 0.10), turn))


static func get_top_mesh(size: Vector3) -> ArrayMesh:
	return CryptShapes.get_made("spire top %s" % size, func(blocks: TombBlocks) -> void:
		blocks.add_drum(Vector3.ZERO, size.x * 0.62, 0.05, size.y, 4)
		for side: float in [-1.0, 1.0]:
			for end: float in [-1.0, 1.0]:
				blocks.add_spike(Vector3(side * size.x * 0.44, 0.0, end * size.x * 0.44), size.x * 0.13, size.y * 0.45)
		blocks.add_box(Vector3(0.0, size.y + 0.4, 0.0), Vector3(0.16, 1.7, 0.16))
		blocks.add_box(Vector3(0.0, size.y + 0.65, 0.0), Vector3(0.85, 0.16, 0.16)))
