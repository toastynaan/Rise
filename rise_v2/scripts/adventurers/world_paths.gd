class_name WorldPaths
extends Node
## Finds ways across the whole floor, for adventurers who have somewhere to
## go. The swarm does not use it: see FlowField.
##
##   WorldPaths.find(self).get_path_between(from, to)
##
## Add to the floor as a Node named "WorldPaths". It reads the walls from
## NavGrid and looks again, now and then, after something has broken.

const GROUP: String = "world_paths"
## The shortest time between two readings of the walls, in seconds.
const _READ_EVERY_MSEC: int = 8000

var _grid: AStarGrid2D = AStarGrid2D.new()
var _nav: NavGrid
var _is_stale: bool = true
var _read_at: int = -_READ_EVERY_MSEC


static func find(node: Node) -> WorldPaths:
	return node.get_tree().get_first_node_in_group(GROUP) as WorldPaths


func _ready() -> void:
	add_to_group(GROUP)
	_connect.call_deferred()


## The places to walk through, in order. Empty when there is no way.
func get_path_between(from: Vector3, to: Vector3) -> PackedVector3Array:
	var result: PackedVector3Array = PackedVector3Array()
	if _nav == null or not _nav.is_built:
		return result
	_read_walls()
	var start: Vector2i = _get_open_cell(from)
	var goal: Vector2i = _get_open_cell(to)
	if start.x < 0 or goal.x < 0:
		return result
	for cell in _grid.get_id_path(start, goal, true):
		result.append(_nav.get_cell_center(cell.y * _nav.width + cell.x))
	return result


func _connect() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	_nav = horde.nav
	_nav.changed.connect(func() -> void: _is_stale = true)


func _read_walls() -> void:
	if not _is_stale or Time.get_ticks_msec() - _read_at < _READ_EVERY_MSEC:
		return
	_is_stale = false
	_read_at = Time.get_ticks_msec()
	if _grid.region.size.x != _nav.width:
		_grid.region = Rect2i(0, 0, _nav.width, _nav.depth)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
	for cell in _nav.walkable.size():
		@warning_ignore("integer_division")
		_grid.set_point_solid(Vector2i(cell % _nav.width, cell / _nav.width), _nav.walkable[cell] == 0)


## The cell under a place, or an open one beside it. (-1, -1) without one.
func _get_open_cell(place: Vector3) -> Vector2i:
	var cell: Vector2i = Vector2i(floori((place.x - _nav.origin.x) / _nav.cell_size), floori((place.z - _nav.origin.z) / _nav.cell_size))
	for ring in 4:
		for x in range(-ring, ring + 1):
			for z in range(-ring, ring + 1):
				var near: Vector2i = cell + Vector2i(x, z)
				if _grid.region.has_point(near) and not _grid.is_point_solid(near):
					return near
	return Vector2i(-1, -1)
