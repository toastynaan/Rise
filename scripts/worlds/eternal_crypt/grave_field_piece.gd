class_name GraveFieldPiece
extends CryptPiece
## Rows of graves behind an iron fence, with a dead tree. Everything small in
## it shatters when the player runs through. Some fields have a soul lantern in
## their middle. A field can also hold the grave of a master.

const _ROW_GAP: float = 3.7
const _STONE_GAP: float = 2.5
const _HALF: float = 9.3
const _MISSING: float = 0.14
const _FENCE: float = 0.62
const _TREE: Vector3 = Vector3(1.0, 8.5, 1.0)

var _has_lantern: bool = false


func _init(has_lantern: bool = false) -> void:
	_has_lantern = has_lantern
	radius = 12.0
	purpose = Purpose.SCENERY
	if has_lantern:
		purpose = Purpose.FIGHT


func build_here(crypt: EternalCrypt, spot: Spot) -> void:
	var middle: float = 0.0
	if gift != Gift.NONE:
		put_gift(crypt, spot.at, spot.yaw)
		middle = 5.0
	elif _has_lantern:
		crypt.add_lantern(spot.at)
		middle = 2.6
	_add_rows(crypt, spot, middle)
	_add_fence(crypt, spot)
	var tree_at: Vector2 = spot.out([-1.0, 1.0][spot.dice.randi_range(0, 1)] * 7.0, 8.2)
	crypt.add_tall(get_tree_mesh(), _TREE, tree_at, spot.dice.randf() * TAU, CryptLook.get_iron(), 8.0)
	crypt.props.add_candles(spot.out(0.0, -7.6), 1.1)


func _add_rows(crypt: EternalCrypt, spot: Spot, middle: float) -> void:
	var row: float = -_HALF + 1.2
	while row < _HALF:
		var x: float = -_HALF + 0.8
		while x < _HALF:
			var at: Vector2 = Vector2(x, row)
			# The way through the middle stays open.
			if absf(x) > 1.6 and at.length() > middle and spot.dice.randf() > _MISSING:
				_add_grave(crypt, spot, at)
			x += _STONE_GAP
		row += _ROW_GAP


func _add_grave(crypt: EternalCrypt, spot: Spot, at: Vector2) -> void:
	var luck: float = spot.dice.randf()
	var kind: CryptProps.Kind = CryptProps.Kind.STONE
	if luck > 0.94:
		kind = CryptProps.Kind.SKULLS
	elif luck > 0.82:
		kind = CryptProps.Kind.NEEDLE
	elif luck > 0.58:
		kind = CryptProps.Kind.CROSS
	crypt.props.add(kind, spot.out(at.x, at.y), spot.yaw, spot.dice)
	if spot.dice.randf() < 0.7:
		crypt.props.add(CryptProps.Kind.MOUND, spot.out(at.x, at.y - 1.6), spot.yaw)


func _add_fence(crypt: EternalCrypt, spot: Spot) -> void:
	for side in 4:
		var turn: float = side * PI * 0.5
		for n in 6:
			var along: float = (n - 2.5) * 3.1
			# A gap in the middle of the front and of the back.
			if side % 2 == 0 and absf(along) < 2.0 or spot.dice.randf() > _FENCE:
				continue
			var place: Vector2 = Vector2(along, -_HALF - 0.7).rotated(-turn)
			crypt.props.add(CryptProps.Kind.FENCE, spot.out(place.x, place.y), spot.yaw + turn)


## A bare black tree.
static func get_tree_mesh() -> ArrayMesh:
	return CryptShapes.get_made("dead tree", func(blocks: TombBlocks) -> void:
		blocks.add_curve([Vector3(0, -0.4, 0), Vector3(0.25, 1.8, 0.1), Vector3(-0.15, 3.9, 0.0), Vector3(0.35, 6.0, -0.2), Vector3(0.1, 8.2, 0.1)] as Array[Vector3], [0.62, 0.42, 0.32, 0.18, 0.04] as Array[float], 6)
		for n in 7:
			var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, n * 2.3)
			var from: Vector3 = Vector3(0.05, 2.7 + n * 0.62, 0.0)
			var knee: Vector3 = from + way * (1.9 - n * 0.13) + Vector3.UP * 0.55
			blocks.add_curve([from, knee, knee + way * 0.7 + Vector3.UP * 1.5] as Array[Vector3], [0.17, 0.11, 0.02] as Array[float], 4)
			blocks.add_limb(knee, knee + way.rotated(Vector3.UP, 0.9) * 1.1 + Vector3.UP * 0.5, 0.08, 0.02, 4))
