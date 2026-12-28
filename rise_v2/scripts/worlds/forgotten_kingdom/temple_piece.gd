class_name TemplePiece
extends WorldPiece
## A temple without a roof: two rows of columns with beams of stone on them.
## One column falls against the next. `place` puts a shrine into it.

const _COLUMNS: int = 5
const _GAP: float = 4.0
const _SIDE: float = 7.2
const _HEIGHT: float = 7.5

## The title of the shrine in its middle, or nothing.
var shrine: String = ""


func _init() -> void:
	radius = 10.5
	purpose = Purpose.REWARD


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 9.5, 3.5)
	shape.paint_disc(WorldShape.WORN, spot.at, 7.6, 9.2)


func build(world: WorldFloor, spot: Spot) -> void:
	var mason: KingdomMason = KingdomMason.new(world, spot)
	var props: KingdomProps = (world as ForgottenKingdom).props
	for side: float in [-1.0, 1.0]:
		var last: RuinColumn = null
		for n in _COLUMNS:
			if spot.dice.randf() < 0.16:
				last = null
				continue
			var z: float = (n - (_COLUMNS - 1) * 0.5) * _GAP
			var column: RuinColumn = TopplingTower.raise_column(world, spot.out(side * _SIDE, z), _HEIGHT, 1.5)
			if last != null and spot.dice.randf() < 0.8:
				_add_beam(mason, side * _SIDE, z - _GAP * 0.5, last, column)
			last = column
	mason.add_wall(-3.4, 9.6, 0, KingdomShapes.Wall.BROKEN)
	mason.add_wall(3.4, 9.6, 0, KingdomShapes.Wall.WINDOW)
	for side: float in [-1.0, 1.0]:
		props.add_heap(KingdomProps.Kind.URN, spot.out(side * 4.8, 7.4), 3, 1.2, spot.dice)
	if shrine != "":
		world.add_place("shrine", spot.at, shrine, Color(1.0, 0.78, 0.36), spot.yaw)
	else:
		TopplingTower.raise_king(world, spot.out(0.0, 4.5), 9.0, spot.yaw)


## A beam from one column to the next. It falls when one of them does.
func _add_beam(mason: KingdomMason, x: float, z: float, one: RuinColumn, other: RuinColumn) -> void:
	var blocks: MeshBlocks = MeshBlocks.new()
	var size: Vector3 = Vector3(_GAP + 1.5, 1.2, 1.7)
	blocks.add_box(Vector3(0.0, 0.42, 0.0), Vector3(size.x, 0.84, size.z * 0.86))
	blocks.add_box(Vector3(0.0, 1.0, 0.0), Vector3(size.x + 0.1, 0.34, size.z * 1.12))
	var mesh: ArrayMesh = blocks.make()
	mesh.surface_set_material(0, KingdomLook.get_stone())
	var beam: KingdomWall = mason.add_part(mesh, size, x, z, PI * 0.5, _HEIGHT - 0.25)
	beam.collision_layer = 0
	beam.rest_on(one)
	beam.rest_on(other)
