class_name CampPiece
extends WorldPiece
## Where the miners rested: a scaffold that comes down when a foot of it
## breaks, crates, barrels, lamps and, in one of them, a chest.

const _STOREY: Vector3 = Vector3(4.2, 3.5, 4.2)

var _has_chest: bool


func _init(has_chest: bool) -> void:
	_has_chest = has_chest
	radius = 8.5
	purpose = Purpose.REWARD


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, radius * 0.8, 3.0)
	shape.paint_disc(WorldShape.WORN, spot.at, radius * 0.4, radius * 0.8)


func build(world: WorldFloor, spot: Spot) -> void:
	add_scaffold(world, spot.out(-3.4, 3.2), spot.yaw + spot.dice.randf_range(-0.2, 0.2), spot.dice.randi_range(2, 3))
	if _has_chest:
		world.add_chest(spot.out(2.6, 2.4))
	var props: DepthsProps = DepthsProps.of(world)
	props.put(DepthsProps.Kind.LAMP, spot.out(0.4, 5.0), spot.yaw)
	props.put(DepthsProps.Kind.LAMP, spot.out(-5.6, -3.4), spot.yaw + 2.0)
	props.put(DepthsProps.Kind.LAMP, spot.out(5.6, -2.6), spot.yaw + 0.4)
	props.strew(DepthsProps.Kind.CRATE, spot.out(4.6, 0.6), 0.6, 2.8, 6, spot.dice, 0.9, 1.3)
	props.strew(DepthsProps.Kind.BARREL, spot.out(-1.4, -3.6), 0.0, 3.0, 6, spot.dice, 0.9, 1.2)


## Storeys of wood on top of each other. Each falls when the one below breaks.
static func add_scaffold(world: WorldFloor, at: Vector2, yaw: float, storeys: int) -> void:
	world.mason.material = DepthsLook.get_wood()
	world.mason.force = 8.0
	world.mason.dust_color = Color(0.50, 0.38, 0.26)
	var below: BreakPiece = null
	for n in storeys:
		var size: Vector3 = _STOREY * Vector3(1.0 - 0.06 * n, 1.0, 1.0 - 0.06 * n)
		var storey: BreakPiece = world.mason.add_piece(at, size, yaw + 0.05 * n, n * _STOREY.y, MineShapes.get_storey(size))
		if below != null:
			storey.rest_on(below)
		below = storey
