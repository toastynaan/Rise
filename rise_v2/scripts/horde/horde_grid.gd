class_name HordeGrid
extends RefCounted
## Sorts the enemies into grid cells every tick, so "who is near this
## point?" does not need to look at every enemy.
##
## It uses the same cells as NavGrid. Each cell holds a chain of enemies:
## heads[cell] is the first enemy in the cell, nexts[enemy] is the one
## after it, and -1 ends the chain.
##
## Owned by HordeSim. HordeSeparation reads `heads` and `nexts` directly.

var heads: PackedInt32Array = PackedInt32Array()
var nexts: PackedInt32Array = PackedInt32Array()

var _nav: NavGrid
var _results: PackedInt32Array = PackedInt32Array()


func _init(nav: NavGrid, max_agents: int) -> void:
	_nav = nav
	heads.resize(nav.width * nav.depth)
	heads.fill(-1)
	nexts.resize(max_agents)


## Puts every enemy into its cell. Also fills agents.cells.
func rebuild(agents: HordeAgents) -> void:
	heads.fill(-1)
	var positions: PackedVector3Array = agents.positions
	var cells: PackedInt32Array = agents.cells
	var origin_x: float = _nav.origin.x
	var origin_z: float = _nav.origin.z
	var inverse_cell: float = 1.0 / _nav.cell_size
	var last_x: int = _nav.width - 1
	var last_z: int = _nav.depth - 1
	var width: int = _nav.width

	for i in agents.count:
		var position: Vector3 = positions[i]
		var cell_x: int = clampi(int((position.x - origin_x) * inverse_cell), 0, last_x)
		var cell_z: int = clampi(int((position.z - origin_z) * inverse_cell), 0, last_z)
		var cell: int = cell_z * width + cell_x
		cells[i] = cell
		nexts[i] = heads[cell]
		heads[cell] = i


## Indices of the living enemies whose centre is within `radius` of
## `center`, measured flat on the ground.
##
## The returned array is reused. Read it before the next query.
func query_circle(agents: HordeAgents, center: Vector3, radius: float) -> PackedInt32Array:
	_results.clear()
	var positions: PackedVector3Array = agents.positions
	var healths: PackedFloat32Array = agents.healths
	var inverse_cell: float = 1.0 / _nav.cell_size
	var width: int = _nav.width
	var low_x: int = clampi(int((center.x - radius - _nav.origin.x) * inverse_cell), 0, width - 1)
	var high_x: int = clampi(int((center.x + radius - _nav.origin.x) * inverse_cell), 0, width - 1)
	var low_z: int = clampi(int((center.z - radius - _nav.origin.z) * inverse_cell), 0, _nav.depth - 1)
	var high_z: int = clampi(int((center.z + radius - _nav.origin.z) * inverse_cell), 0, _nav.depth - 1)
	var radius_squared: float = radius * radius

	for cell_z in range(low_z, high_z + 1):
		for cell_x in range(low_x, high_x + 1):
			var i: int = heads[cell_z * width + cell_x]
			while i != -1:
				var position: Vector3 = positions[i]
				var offset_x: float = position.x - center.x
				var offset_z: float = position.z - center.z
				if offset_x * offset_x + offset_z * offset_z <= radius_squared and healths[i] > 0.0:
					_results.append(i)
				i = nexts[i]
	return _results
