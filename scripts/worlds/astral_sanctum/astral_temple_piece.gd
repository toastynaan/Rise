class_name AstralTemplePiece
extends WorldPiece
## A small round temple. Its columns still stand, its dome hangs above them in
## pieces and comes down when they fall. In the middle is a place that gives
## something: which one is up to the plan.
##
##   stand(AstralTemplePiece.new("shrine", "Shrine of the Pole Star", color), at)

const _COLUMNS: int = 8
const _OUT: float = 7.4
const _HEIGHT: float = 6.2

var _place: String = ""
var _title: String = ""
var _color: Color = AstralLook.GOLD


## The script of the place, as in WorldFloor.add_place(). Empty for none.
func _init(place: String = "", title: String = "", color: Color = AstralLook.GOLD) -> void:
	radius = 9.0
	purpose = Purpose.REWARD
	_place = place
	_title = title
	_color = color


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, 8.4, 3.5)
	shape.paint_disc(WorldShape.WORN, spot.at, 7.4, 9.6)


func build(world: WorldFloor, spot: Spot) -> void:
	if _place != "":
		world.add_place(_place, spot.at, _title, _color, spot.yaw)
	var dome: BreakPiece = _add_dome(world, spot)
	for n in _COLUMNS:
		# The way in stays open, and one or two have fallen long ago.
		if n == 0 or spot.dice.randf() < 0.14:
			continue
		var angle: float = TAU * n / _COLUMNS - PI * 0.5
		var column: MarbleColumn = AstralProps.add_column(world, spot.out(cos(angle) * _OUT, sin(angle) * _OUT), _HEIGHT, 1.25)
		if n % 3 == 0:
			dome.rest_on(column)
	AstralProps.add_lamps(world, [spot.out(-2.2, -8.6), spot.out(2.2, -8.6)])


## A broken ring over the columns, with the ribs of a dome that hang apart.
func _add_dome(world: WorldFloor, spot: Spot) -> BreakPiece:
	var blocks: MeshBlocks = MeshBlocks.new()
	for n in 16:
		if n == 3 or n == 4 or n == 11:
			continue
		var angle: float = TAU * n / 16.0
		var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		blocks.add_box(out * _OUT + Vector3.UP * (0.4 + 0.12 * sin(n * 4.0)), Vector3(1.5, 0.8, _OUT * TAU / 16.0 * 0.97), Basis(Vector3.UP, -angle))
		if n % 2 == 0:
			for step in 3:
				var rise: float = 0.32 + 0.38 * step
				blocks.add_box(out * _OUT * cos(rise) + Vector3.UP * (1.3 + sin(rise) * 5.0 + 0.25 * step), Vector3(0.5, 1.9, 1.0), Basis(Vector3.UP, -angle) * Basis(Vector3.BACK, rise + 0.12 * sin(n + step * 2.0)))
	world.mason.material = AstralLook.get_marble(0.9)
	world.mason.force = 13.0
	world.mason.dust_color = AstralLook.DUST
	var dome: BreakPiece = world.mason.add_piece(spot.at, Vector3(_OUT * 2.0, 3.0, _OUT * 2.0), spot.yaw, _HEIGHT + 0.2, blocks.make())
	dome.collision_layer = 0
	return dome
