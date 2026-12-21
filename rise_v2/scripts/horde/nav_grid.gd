class_name NavGrid
extends Node3D
## A 2D grid laid over the floor. Each cell knows its floor height and
## whether enemies may stand on it.
##
## Add as a child of Horde, named "NavGrid". HordeSim builds it on the first
## physics tick by casting rays down onto the level. Everything on the
## "world" physics layer counts as floor or wall.
##
## Swarm enemies do not use physics collision. They read this grid instead,
## which is what lets hundreds of them move cheaply.
##
## The grid covers one storey. Anything higher than max_walkable_height
## above the grid's origin is treated as a wall.

signal changed

@export var cell_size: float = 1.5
## The corner of the grid with the lowest X and Z. Y is the floor level.
@export var origin: Vector3 = Vector3(-45.0, 0.0, -45.0)
## Number of cells along X.
@export var width: int = 60
## Number of cells along Z.
@export var depth: int = 60
## Cells higher than this above the origin are walls.
@export var max_walkable_height: float = 3.0
## The tallest ledge an enemy can climb.
@export var max_climb: float = 2.5
## The tallest step an enemy walks up without climbing.
@export var step_height: float = 0.5
@export_flags_3d_physics var world_mask: int = 1

var heights: PackedFloat32Array = PackedFloat32Array()
## 1 where enemies may stand, 0 elsewhere.
var walkable: PackedByteArray = PackedByteArray()
var is_built: bool = false

var _pending_areas: Array[AABB] = []
var _pending_wait: int = 0


## Samples every cell. Call from a physics tick, after the level has loaded.
func build() -> void:
	heights.resize(width * depth)
	walkable.resize(width * depth)
	for cell in width * depth:
		_sample_cell(cell)
	is_built = true
	changed.emit()


## The cell under a position, or -1 when the position is off the grid.
func cell_at(position: Vector3) -> int:
	var cell_x: int = floori((position.x - origin.x) / cell_size)
	var cell_z: int = floori((position.z - origin.z) / cell_size)
	if cell_x < 0 or cell_x >= width or cell_z < 0 or cell_z >= depth:
		return -1
	return cell_z * width + cell_x


## Floor height under a position. Off the grid this is the origin's height.
func height_at(position: Vector3) -> float:
	var cell: int = cell_at(position)
	if cell == -1 or not is_built:
		return origin.y
	return heights[cell]


func is_walkable_at(position: Vector3) -> bool:
	var cell: int = cell_at(position)
	return cell != -1 and is_built and walkable[cell] == 1


## True if no wall stands on the straight line between two points. Ledges
## that can be climbed do not count as walls.
func has_clear_line(from: Vector3, to: Vector3) -> bool:
	var steps: int = maxi(ceili(from.distance_to(to) / (cell_size * 0.5)), 1)
	for step in steps + 1:
		if not is_walkable_at(from.lerp(to, float(step) / steps)):
			return false
	return true


## Asks for the cells inside `area` to be sampled again, for example after
## a wall there has broken. The sampling happens a few ticks later, once
## the physics engine has removed the wall's collider.
func queue_resample(area: AABB) -> void:
	_pending_areas.append(area)
	_pending_wait = 3


## Called by HordeSim once per physics tick.
func process_pending() -> void:
	if _pending_areas.is_empty():
		return
	_pending_wait -= 1
	if _pending_wait > 0:
		return
	for area in _pending_areas:
		_resample_area(area)
	_pending_areas.clear()
	changed.emit()


func _resample_area(area: AABB) -> void:
	var low_x: int = clampi(floori((area.position.x - origin.x) / cell_size), 0, width - 1)
	var high_x: int = clampi(floori((area.end.x - origin.x) / cell_size), 0, width - 1)
	var low_z: int = clampi(floori((area.position.z - origin.z) / cell_size), 0, depth - 1)
	var high_z: int = clampi(floori((area.end.z - origin.z) / cell_size), 0, depth - 1)
	for cell_z in range(low_z, high_z + 1):
		for cell_x in range(low_x, high_x + 1):
			_sample_cell(cell_z * width + cell_x)


## Casts five rays down into one cell: the middle and four points around
## it. The highest hit is the cell's height. A ray that hits nothing means
## the cell hangs over a hole, so it is not walkable.
func _sample_cell(cell: int) -> void:
	var cell_x: int = cell % width
	@warning_ignore("integer_division")
	var cell_z: int = cell / width
	var center_x: float = origin.x + (cell_x + 0.5) * cell_size
	var center_z: float = origin.z + (cell_z + 0.5) * cell_size
	var spread: float = cell_size * 0.35
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

	var highest: float = -INF
	var all_hit: bool = true
	for sample in 5:
		var sample_x: float = center_x
		var sample_z: float = center_z
		match sample:
			1:
				sample_x -= spread
				sample_z -= spread
			2:
				sample_x += spread
				sample_z -= spread
			3:
				sample_x -= spread
				sample_z += spread
			4:
				sample_x += spread
				sample_z += spread
		var from: Vector3 = Vector3(sample_x, origin.y + 30.0, sample_z)
		var to: Vector3 = Vector3(sample_x, origin.y - 5.0, sample_z)
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, world_mask)
		var result: Dictionary = space.intersect_ray(query)
		if result.is_empty():
			all_hit = false
		else:
			highest = maxf(highest, (result["position"] as Vector3).y)

	if not all_hit:
		heights[cell] = origin.y
		walkable[cell] = 0
		return
	heights[cell] = highest
	if highest - origin.y <= max_walkable_height:
		walkable[cell] = 1
	else:
		walkable[cell] = 0
