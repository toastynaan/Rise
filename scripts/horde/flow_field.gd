class_name FlowField
extends RefCounted
## One shared map that tells every enemy which way to walk to reach the
## player.
##
## Each cell stores how many steps it is from the player's cell. An enemy
## walks toward whichever neighbour cell has the lowest number. All enemies
## share the one map, so a horde of 500 costs the same as a horde of 5.
##
## The map is rebuilt when the player moves to a new cell. The work is
## spread over several ticks (see advance()), and enemies keep using the
## old map until the new one is finished.
##
## On a large map `reach` keeps the map to the ground around the player.
## Cells further than that many steps away count as having no path.
##
## If the player gets somewhere no enemy can follow, the last good map stays
## in use. The swarm then keeps coming, as near as it can get.
##
## Rules: enemies can drop any height, climb up to NavGrid.max_climb, and
## never enter a cell that is not walkable.
##
## Owned by HordeSim.

const UNREACHED: int = 1 << 30
## A map with fewer cells than this means the player is shut in.
const SHUT_IN_CELLS: int = 200

const _NEIGHBOR_X: Array[int] = [1, -1, 0, 0, 1, 1, -1, -1]
const _NEIGHBOR_Z: Array[int] = [0, 0, 1, -1, 1, -1, 1, -1]

## Steps from each cell to the player. UNREACHED where there is no path.
var distances: PackedInt32Array = PackedInt32Array()

## True while the player stands somewhere the swarm cannot get to.
var is_shut_in: bool = false

## The most steps from the player the map covers. 0 covers everything.
var reach: int = 0

var _nav: NavGrid
var _building: PackedInt32Array = PackedInt32Array()
var _queue: PackedInt32Array = PackedInt32Array()
var _queue_head: int = 0
var _queue_tail: int = 0
var _is_building: bool = false
var _has_good_map: bool = false
var _built_target: int = -1
var _wanted_target: int = -1


func _init(nav: NavGrid) -> void:
	_nav = nav
	var cell_count: int = nav.width * nav.depth
	distances.resize(cell_count)
	distances.fill(UNREACHED)
	_building.resize(cell_count)
	_queue.resize(cell_count)


## Asks for a map that leads to `target_cell`. Cheap to call every tick.
func request(target_cell: int) -> void:
	if target_cell == -1 or _nav.walkable[target_cell] == 0:
		return
	_wanted_target = target_cell


## Throws away what is known, for example after a wall has broken.
func invalidate() -> void:
	_built_target = -1


## Does up to `max_cells` cells of rebuild work. Call once per tick.
func advance(max_cells: int) -> void:
	if not _is_building:
		if _wanted_target == -1 or _wanted_target == _built_target:
			return
		_start(_wanted_target)

	var heights: PackedFloat32Array = _nav.heights
	var width: int = _nav.width
	var depth: int = _nav.depth
	var processed: int = 0
	while _queue_head < _queue_tail and processed < max_cells:
		var cell: int = _queue[_queue_head]
		_queue_head += 1
		processed += 1
		var cell_x: int = cell % width
		@warning_ignore("integer_division")
		var cell_z: int = cell / width
		var next_distance: int = _building[cell] + 1
		if reach > 0 and next_distance > reach:
			continue
		var height: float = heights[cell]
		if cell_x > 0:
			_visit(cell - 1, height, next_distance)
		if cell_x < width - 1:
			_visit(cell + 1, height, next_distance)
		if cell_z > 0:
			_visit(cell - width, height, next_distance)
		if cell_z < depth - 1:
			_visit(cell + width, height, next_distance)

	if _queue_head >= _queue_tail:
		_finish()


## The flat direction an enemy in `cell` should walk. Zero when the cell
## has no path to the player.
func direction_from(cell: int) -> Vector2:
	var best: int = distances[cell]
	if best == UNREACHED:
		return Vector2.ZERO
	var width: int = _nav.width
	var cell_x: int = cell % width
	@warning_ignore("integer_division")
	var cell_z: int = cell / width
	var height: float = _nav.heights[cell]
	var direction: Vector2 = Vector2.ZERO

	for n in 8:
		var next_x: int = cell_x + _NEIGHBOR_X[n]
		var next_z: int = cell_z + _NEIGHBOR_Z[n]
		if next_x < 0 or next_x >= width or next_z < 0 or next_z >= _nav.depth:
			continue
		var neighbor: int = next_z * width + next_x
		if distances[neighbor] >= best:
			continue
		if _nav.heights[neighbor] - height > _nav.max_climb:
			continue
		if n >= 4 and not _can_cut_corner(cell, cell_x, cell_z, n):
			continue
		best = distances[neighbor]
		direction = Vector2(_NEIGHBOR_X[n], _NEIGHBOR_Z[n])
	return direction.normalized()


## A diagonal step is only allowed when both cells beside it are open and
## level, so enemies do not clip wall corners or ledge corners.
func _can_cut_corner(cell: int, cell_x: int, cell_z: int, n: int) -> bool:
	var side_a: int = cell_z * _nav.width + cell_x + _NEIGHBOR_X[n]
	var side_b: int = (cell_z + _NEIGHBOR_Z[n]) * _nav.width + cell_x
	var height: float = _nav.heights[cell]
	for side in [side_a, side_b]:
		if distances[side] == UNREACHED:
			return false
		if absf(_nav.heights[side] - height) > _nav.step_height:
			return false
	return true


func _start(target_cell: int) -> void:
	_building.fill(UNREACHED)
	_building[target_cell] = 0
	_queue[0] = target_cell
	_queue_head = 0
	_queue_tail = 1
	_built_target = target_cell
	_is_building = true


## `from_height` is the height of the cell nearer the player. An enemy
## walking the other way, from `cell` into it, climbs the difference.
func _visit(cell: int, from_height: float, distance: int) -> void:
	if _building[cell] != UNREACHED or _nav.walkable[cell] == 0:
		return
	if from_height - _nav.heights[cell] > _nav.max_climb:
		return
	_building[cell] = distance
	_queue[_queue_tail] = cell
	_queue_tail += 1


func _finish() -> void:
	_is_building = false
	is_shut_in = _queue_tail < SHUT_IN_CELLS
	if is_shut_in and _has_good_map:
		return
	_has_good_map = not is_shut_in
	var finished: PackedInt32Array = _building
	_building = distances
	distances = finished
