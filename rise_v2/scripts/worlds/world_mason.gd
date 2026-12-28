class_name WorldMason
extends RefCounted
## Builds things out of pieces that break: walls, houses, towers, arches,
## stairs. Every WorldFloor has one, as `mason`.
##
##   mason.material = WorldLook.make_stone(Color(0.7, 0.6, 0.5), 0.7, 1.0)
##   mason.add_wall(Vector2(-6, 0), Vector2(6, 0), 5.0)
##   mason.add_tower(Vector2(20, 4), 3.6, 9.0)
##
## `material`, `force` and `dust_color` count for all that is built after they
## were set. How hard things are: 3 for a crate, 9 for wood, 14 for old stone,
## 24 for strong stone, 40 for what only a build near the end can break.
##
## The swarm sees walls in cells of 1.5 m. Leave gaps of at least 3 m to walk
## through, and nothing above them: NavGrid reads heights from above, so a beam
## looks like a wall. add_arch() takes care of that.

## The longest piece of a wall.
const _PIECE: float = 4.5
## Walls higher than this are made of two rows, and the upper one can fall.
const _ROW: float = 3.6

static var _boxes: Dictionary = {}

var material: Material
var force: float = 14.0
var dust_color: Color = Color(0.7, 0.66, 0.6)

var _world: WorldFloor


func _init(world: WorldFloor) -> void:
	_world = world


## The same box for all pieces of one size, so they are drawn together.
static func get_box(size: Vector3) -> Mesh:
	var key: Vector3 = size.snapped(Vector3.ONE * 0.01)
	if not _boxes.has(key):
		var blocks: MeshBlocks = MeshBlocks.new()
		blocks.add_box(Vector3.ZERO, size)
		_boxes[key] = blocks.make()
	return _boxes[key]


## One piece that breaks. `above` lifts its base off the ground, `mesh` gives
## it another shape than a box. The mesh stands on its origin inside `size`.
func add_piece(at: Vector2, size: Vector3, yaw: float = 0.0, above: float = 0.0, mesh: Mesh = null) -> BreakPiece:
	var piece: BreakPiece = BreakPiece.new()
	piece.size = size
	piece.whole_mesh = mesh
	piece.material = material
	piece.break_force = force
	piece.dust_color = dust_color
	return _world.put(_world.add(piece, "Piece"), at, yaw, above) as BreakPiece


## A wall from one place to another. `ruin` from 0 to 1 is how much of it has
## fallen. Returns its lower row.
func add_wall(from: Vector2, to: Vector2, height: float, thickness: float = 1.2, ruin: float = 0.0) -> Array[BreakPiece]:
	var count: int = maxi(roundi(from.distance_to(to) / _PIECE), 1)
	var length: float = from.distance_to(to) / count
	var yaw: float = -(to - from).angle()
	var result: Array[BreakPiece] = []
	for n in count:
		var at: Vector2 = from.lerp(to, (n + 0.5) / count)
		if _world.dice.randf() < ruin * 0.35:
			continue
		var low: float = height
		if height > _ROW * 1.4:
			low = _ROW
		if _world.dice.randf() < ruin:
			result.append(add_piece(at, Vector3(length, low * _world.dice.randf_range(0.35, 0.8), thickness), yaw, -0.3))
			continue
		var foot: BreakPiece = add_piece(at, Vector3(length, low + 0.3, thickness), yaw, -0.3)
		result.append(foot)
		if low < height:
			add_piece(at, Vector3(length * 0.98, height - low, thickness * 0.86), yaw, low).rest_on(foot)
	return result


## Four walls around a room, with a door on the side `yaw` looks to. `size` is
## its width and depth. With a roof it is a house, and the roof falls when a
## wall goes.
func add_house(at: Vector2, size: Vector2, height: float, yaw: float = 0.0, ruin: float = 0.2, has_roof: bool = false, door: float = 3.6) -> Array[BreakPiece]:
	var spot: WorldPiece.Spot = WorldPiece.Spot.new(at, yaw)
	var x: float = size.x * 0.5
	var z: float = size.y * 0.5
	var walls: Array[BreakPiece] = []
	walls.append_array(add_wall(spot.out(-x, z), spot.out(x, z), height, 1.2, ruin))
	walls.append_array(add_wall(spot.out(-x, -z), spot.out(-x, z), height, 1.2, ruin))
	walls.append_array(add_wall(spot.out(x, -z), spot.out(x, z), height, 1.2, ruin))
	walls.append_array(add_wall(spot.out(-x, -z), spot.out(-door * 0.5, -z), height, 1.2, ruin))
	walls.append_array(add_wall(spot.out(door * 0.5, -z), spot.out(x, -z), height, 1.2, ruin))
	if has_roof and not walls.is_empty():
		var roof: BreakPiece = add_piece(at, Vector3(size.x + 0.8, 0.9, size.y + 0.8), yaw, height)
		# NavGrid must see the room under it, not the roof.
		roof.collision_layer = 0
		for wall in walls:
			roof.rest_on(wall)
	return walls


## A round tower of three pieces for each floor. The higher ones rest on the
## lower ones, so it comes down when its foot breaks.
func add_tower(at: Vector2, radius: float, height: float, sides: int = 8) -> Array[BreakPiece]:
	var rows: int = maxi(roundi(height / _ROW), 1)
	var row_height: float = height / rows
	var below: BreakPiece = null
	var result: Array[BreakPiece] = []
	for row in rows:
		var narrow: float = 1.0 - 0.10 * row
		var blocks: MeshBlocks = MeshBlocks.new()
		blocks.add_drum(Vector3.ZERO, radius * narrow, radius * narrow * 0.93, row_height, sides)
		blocks.add_drum(Vector3.UP * row_height * 0.88, radius * narrow * 1.06, radius * narrow * 1.06, row_height * 0.12, sides)
		var piece: BreakPiece = add_piece(at, Vector3(radius * 1.8 * narrow, row_height, radius * 1.8 * narrow), 0.0, row * row_height - 0.3, blocks.make())
		if below != null:
			piece.rest_on(below)
		below = piece
		result.append(piece)
	return result


## Two posts with an arch over them. Everyone can walk through: only the posts
## are solid. The arch falls when a post breaks. `yaw` is the way it looks.
func add_arch(at: Vector2, width: float, height: float, yaw: float = 0.0, thickness: float = 1.6) -> Array[BreakPiece]:
	var spot: WorldPiece.Spot = WorldPiece.Spot.new(at, yaw)
	var post: float = maxf(width * 0.16, 1.4)
	var spring: float = height * 0.62
	var blocks: MeshBlocks = MeshBlocks.new()
	var stones: int = 9
	var reach: float = (width + post) * 0.5
	for n in stones:
		var angle: float = PI * (n + 0.5) / stones
		var out: Vector3 = Vector3(cos(angle) * reach, sin(angle) * (height - spring), 0.0)
		blocks.add_box(out, Vector3(post * 0.95, reach * PI / stones * 1.02, thickness * 0.92), Basis(Vector3.BACK, angle))
	var top: BreakPiece = add_piece(at, Vector3(width + post * 2.0, height - spring + post * 0.5, thickness), yaw, spring, blocks.make())
	top.collision_layer = 0
	var result: Array[BreakPiece] = [top]
	for side: float in [-1.0, 1.0]:
		var foot: BreakPiece = add_piece(spot.out(side * reach, 0.0), Vector3(post, spring + 0.3, thickness), yaw, -0.3)
		top.rest_on(foot)
		result.append(foot)
	return result


## Columns side by side in two rows, for a street or a hall.
func add_colonnade(from: Vector2, to: Vector2, half_width: float, gap: float = 6.0, height: float = 6.0) -> void:
	var way: Vector2 = (to - from).normalized()
	var count: int = maxi(int(from.distance_to(to) / gap), 1)
	for n in count + 1:
		for side: float in [-1.0, 1.0]:
			var at: Vector2 = from + way * gap * n + way.orthogonal() * side * half_width
			if _world.dice.randf() < 0.8:
				_world.add_column(at, height * _world.dice.randf_range(0.6, 1.0), 1.3)
