class_name MarketPiece
extends WorldPiece
## An old market square full of stalls, crates and urns. Nothing here stops a
## runner, and everything breaks. A fountain without water stands in its middle.

const _ROWS: int = 2
const _STALLS: int = 4


func _init() -> void:
	radius = 10.5
	purpose = Purpose.REWARD


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 9.0, 3.5)
	shape.paint_disc(WorldShape.WORN, spot.at, 8.4, 10.0)


func build(world: WorldFloor, spot: Spot) -> void:
	var props: KingdomProps = (world as ForgottenKingdom).props
	for row in _ROWS:
		for n in _STALLS:
			var side: float = 1.0 - 2.0 * row
			var at: Vector2 = spot.out((n - 1.5) * 4.6 + spot.dice.randf_range(-0.4, 0.4), side * 6.2)
			props.add(KingdomProps.Kind.STALL, at, spot.yaw + PI * row + spot.dice.randf_range(-0.12, 0.12))
			props.add_heap([KingdomProps.Kind.CRATE, KingdomProps.Kind.URN, KingdomProps.Kind.BARREL][spot.dice.randi_range(0, 2)], spot.out((n - 1.5) * 4.6, side * 8.6), 3, 1.3, spot.dice)
	for side: float in [-1.0, 1.0]:
		props.add_heap(KingdomProps.Kind.URN, spot.out(side * 7.0, 0.0), 5, 1.8, spot.dice)
		props.add(KingdomProps.Kind.LAMP, spot.out(side * 9.0, -3.0), spot.yaw)
	_add_fountain(world, spot)


## Two bowls on a column, low enough to jump over.
func _add_fountain(world: WorldFloor, spot: Spot) -> void:
	var mason: KingdomMason = KingdomMason.new(world, spot)
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_drum(Vector3.DOWN * 0.3, 2.4, 2.6, 0.95, 10)
	blocks.add_drum(Vector3.UP * 0.6, 0.45, 0.35, 1.3, 8)
	blocks.add_drum(Vector3.UP * 1.8, 0.4, 1.25, 0.45, 10)
	var mesh: ArrayMesh = blocks.make()
	mesh.surface_set_material(0, KingdomLook.get_stone())
	mason.add_part(mesh, Vector3(4.4, 2.2, 4.4), 0.0, 0.0, 0.0, 0.0)
