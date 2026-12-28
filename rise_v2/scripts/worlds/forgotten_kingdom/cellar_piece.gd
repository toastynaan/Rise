class_name CellarPiece
extends WorldPiece
## A ruin with a cellar under its floor. Gold light comes through the slabs.
## Jump on them or blast them, and the floor falls in, with the swarm that
## stands on it. A chest lies below, and a ramp leads out.

const _DEEP: float = 2.3
const _HALF: float = 4.5
const _SLAB: float = 3.0
const _THICK: float = 0.4


func _init() -> void:
	radius = 10.0
	purpose = Purpose.SECRET


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	var top: float = maxf(shape.get_height(spot.at), _DEEP + 0.3)
	shape.level(spot.at, 8.4, 3.0, top)
	# The pit lies along the map, whichever way the ruin looks, so that its
	# walls are straight.
	var at: Vector2 = _get_middle(spot)
	shape.level_box(at, Vector2.ONE * _HALF * 2.0, 0.01, top - _DEEP)
	shape.ramp(Vector3(at.x - 3.0, top - _DEEP, at.y + 4.0), Vector3(at.x - 3.0, top, at.y - 4.5), 1.4, 0.01)
	shape.paint_disc(WorldShape.WORN, at, 6.0, 7.0)


func build(world: WorldFloor, spot: Spot) -> void:
	var mason: KingdomMason = KingdomMason.new(world, spot)
	var props: KingdomProps = (world as ForgottenKingdom).props
	for side: int in [-1, 1]:
		mason.add_wall(side * 4.6, 7.8, 0, KingdomShapes.Wall.WINDOW).rest_on(mason.add_wall(0.0, 7.8, 0, KingdomShapes.Wall.PLAIN))
		mason.add_wall(side * 7.8, 4.6, 1, [KingdomShapes.Wall.BROKEN, KingdomShapes.Wall.WINDOW][spot.dice.randi_range(0, 1)])
	mason.add_wall(-7.8, 0.0, 1, KingdomShapes.Wall.BROKEN)
	props.add_heap(KingdomProps.Kind.CRATE, spot.out(7.0, -4.0), 4, 1.4, spot.dice)
	_add_floor(world, spot)
	var middle: Vector2 = _get_middle(spot)
	var chest: Chest = world.add_chest(middle + Vector2(1.6, 0.4))
	chest.open_radius = 1.9
	for n in 4:
		props.add(KingdomProps.Kind.URN, middle + Vector2(3.6 - 0.9 * n, 3.6), n * 1.3)


## Nine slabs. When one goes, those next to it follow.
func _add_floor(world: WorldFloor, spot: Spot) -> void:
	var middle: Vector2 = _get_middle(spot)
	var top: float = world.shape.get_height(middle + Vector2(0.0, -_HALF - 2.5))
	var slabs: Array[CellarFloor] = []
	for n in 9:
		@warning_ignore("integer_division")
		var at: Vector2 = middle + Vector2(n % 3 - 1, n / 3 - 1) * _SLAB
		var slab: CellarFloor = CellarFloor.new()
		slab.size = Vector3(_SLAB, _THICK, _SLAB)
		slab.whole_mesh = _get_slab_mesh()
		slab.material = ForestLook.get_rock()
		slab.break_force = 8.0
		world.add(slab, "Slab")
		slab.position = Vector3(at.x, top - _THICK + 0.03, at.y)
		if n % 3 > 0:
			_tie(slab, slabs[n - 1])
		if n >= 3:
			_tie(slab, slabs[n - 3])
		slabs.append(slab)


func _tie(one: CellarFloor, other: CellarFloor) -> void:
	one.rest_on(other)
	other.rest_on(one)


static func _get_slab_mesh() -> Mesh:
	var stone: MeshBlocks = MeshBlocks.new()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		stone.add_box(Vector3(corner.x * _SLAB * 0.25, _THICK * 0.5, corner.y * _SLAB * 0.25), Vector3(_SLAB * 0.455, _THICK, _SLAB * 0.455), Basis(Vector3.UP, 0.04 * corner.x))
	var light: MeshBlocks = MeshBlocks.new()
	light.add_box(Vector3(0.0, _THICK * 0.5, 0.0), Vector3(_SLAB, _THICK * 0.7, _SLAB))
	var mesh: ArrayMesh = stone.make()
	mesh.surface_set_material(0, WorldLook.make_stone(Color(0.80, 0.68, 0.50), 1.0))
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, light.make().surface_get_arrays(0))
	mesh.surface_set_material(1, KingdomLook.get_seam())
	return mesh


## On the corners of the ground's grid, or the pit would have slanted sides.
func _get_middle(spot: Spot) -> Vector2:
	return (spot.at / WorldShape.CELL).round() * WorldShape.CELL
