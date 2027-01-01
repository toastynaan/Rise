class_name KingdomProps
extends RefCounted
## The small things in the streets that break at a touch: urns, crates,
## barrels, market stalls, lamps, hedges and mushrooms. Pieces and the plan
## only say where one stands. At the end each kind becomes one SmashField.
##
##   props.add(KingdomProps.Kind.URN, Vector2(4, 10))
##   props.build(world)

enum Kind { URN, CRATE, BARREL, STALL, LAMP, HEDGE, MUSHROOM }

const _LEAF: float = 0.24

var _places: Dictionary = {}


## `size` is a share of its usual size.
func add(kind: Kind, at: Vector2, yaw: float = 0.0, size: float = 1.0) -> void:
	_places.get_or_add(kind, []).append([at, yaw, size])


## `count` of them in a loose heap around a place.
func add_heap(kind: Kind, at: Vector2, count: int, reach: float, dice: RandomNumberGenerator) -> void:
	for n in count:
		var out: Vector2 = Vector2.from_angle(TAU * n / count + dice.randf()) * reach * sqrt(dice.randf_range(0.1, 1.0))
		add(kind, at + out, dice.randf() * TAU, dice.randf_range(0.8, 1.25))


func get_count() -> int:
	var count: int = 0
	for kind: Kind in _places:
		count += _places[kind].size()
	return count


func build(world: WorldFloor) -> void:
	for kind: Kind in _places:
		var field: SmashField = _make_field(kind)
		for place: Array in _places[kind]:
			var turn: Basis = Basis(Vector3.UP, place[1]).scaled(Vector3.ONE * place[2])
			field.places.append(Transform3D(turn, world.on_ground(place[0])))
		world.add(field, String(Kind.find_key(kind)).to_pascal_case())


func _make_field(kind: Kind) -> SmashField:
	var field: SmashField = SmashField.new()
	field.dust_color = Color(0.82, 0.72, 0.56)
	match kind:
		Kind.URN:
			field.mesh = _make_urn()
			field.material = ForestLook.get_flat(KingdomLook.CLAY)
			field.find = 2
		Kind.CRATE:
			field.mesh = PropShapes.make_crate()
			field.material = ForestLook.get_flat(KingdomLook.WOOD.lightened(0.12))
			field.find = 2
		Kind.BARREL:
			field.mesh = _make_barrel()
			field.material = ForestLook.get_flat(KingdomLook.WOOD)
			field.find = 2
		Kind.STALL:
			field.mesh = _make_stall()
			field.material = ForestLook.get_flat(KingdomLook.WOOD)
			field.glow_mesh = _make_awning()
			field.glow_material = ForestLook.get_flat(KingdomLook.CLOTH[0])
			field.touch = 1.7
			field.chunks = 7
			field.chunk_size = 0.55
			field.find = 4
		Kind.LAMP:
			field.mesh = PropShapes.make_lantern_post()
			field.material = ForestLook.get_flat(KingdomLook.WOOD.darkened(0.25))
			field.glow_mesh = PropShapes.make_lantern_light()
			field.glow_material = ForestLook.make_glow(ForestLook.GOLD, 2.4)
			field.find = 2
		Kind.HEDGE:
			field.mesh = _make_hedge()
			field.material = ForestLook.get_leaves(true)
			field.chunks = 0
			field.touch = 1.15
			field.find = 0
			field.dust_color = Color(0.46, 0.60, 0.28)
			field.broke.connect(func(place: Vector3) -> void: LeafPuff.burst(field, place + Vector3.UP * 0.7, 1.1))
		Kind.MUSHROOM:
			field.mesh = PropShapes.make_mushroom_stem()
			field.material = ForestLook.get_flat(Color(0.95, 0.88, 0.74))
			field.glow_mesh = PropShapes.make_mushroom_cap()
			field.glow_material = ForestLook.get_flat(Color(0.93, 0.40, 0.16))
			field.dust_color = Color(1.0, 0.74, 0.40)
	return field


static func _make_urn() -> Mesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_drum(Vector3.DOWN * 0.1, 0.20, 0.42, 0.55, 8)
	blocks.add_drum(Vector3.UP * 0.45, 0.42, 0.20, 0.42, 8)
	blocks.add_drum(Vector3.UP * 0.87, 0.18, 0.27, 0.16, 8)
	return blocks.make()


static func _make_barrel() -> Mesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_drum(Vector3.DOWN * 0.1, 0.36, 0.46, 0.62, 9)
	blocks.add_drum(Vector3.UP * 0.52, 0.46, 0.36, 0.55, 9)
	for height: float in [0.14, 0.80]:
		blocks.add_drum(Vector3.UP * height, 0.44, 0.44, 0.1, 9)
	return blocks.make()


## Four posts and a table. The front looks to -Z.
static func _make_stall() -> Mesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * 1.4, 1.1, -0.9), Vector3(0.14, 2.4, 0.14))
		blocks.add_box(Vector3(side * 1.4, 1.35, 0.9), Vector3(0.14, 2.9, 0.14))
	blocks.add_box(Vector3(0.0, 0.85, 0.0), Vector3(2.8, 0.14, 1.4))
	blocks.add_box(Vector3(0.0, 0.45, 0.5), Vector3(2.6, 0.8, 0.1))
	for n in 4:
		blocks.add_drum(Vector3(-0.95 + 0.62 * n, 0.92, 0.12 * (n % 2)), 0.18, 0.24, 0.26, 6)
	return blocks.make()


## Cloth in long strips, with every other strip a little lower.
static func _make_awning() -> Mesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	var tilt: Basis = Basis(Vector3.RIGHT, -0.25)
	for n in 6:
		var x: float = (n - 2.5) * 0.54
		blocks.add_box(Vector3(x, 2.56 - 0.05 * (n % 2), 0.0), Vector3(0.53, 0.06, 2.4), tilt)
		blocks.add_box(Vector3(x, 2.12 - 0.05 * (n % 2), -1.17), Vector3(0.50, 0.34 + 0.1 * (n % 2), 0.05))
	return blocks.make()


static func _make_hedge() -> Mesh:
	var leaves: LeafShapes = LeafShapes.new(-0.1, 1.5)
	leaves.add_clump(Vector3(0.0, 0.62, 0.0), Vector3(1.05, 0.86, 0.62), 110, _LEAF)
	return leaves.make()
