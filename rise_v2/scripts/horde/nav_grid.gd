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
## above the grid's origin is treated as a wall. Anything lower than
## min_walkable_height is deep water: nobody walks into it, but a body that
## is thrown can fall in. See River.

signal changed

## Something this low does not count as standing on the ground.
const _BARE_WITHIN: float = 0.2

@export var cell_size: float = 1.5
## The corner of the grid with the lowest X and Z. Y is the floor level.
@export var origin: Vector3 = Vector3(-45.0, 0.0, -45.0)
## Number of cells along X.
@export var width: int = 60
## Number of cells along Z.
@export var depth: int = 60
## Cells higher than this above the origin are walls.
@export var max_walkable_height: float = 3.0
## Cells lower than this, measured from the origin, are deep water.
@export var min_walkable_height: float = -1.0
## The tallest ledge an enemy can climb.
@export var max_climb: float = 2.5
## The tallest step an enemy walks up without climbing.
@export var step_height: float = 0.5
@export_flags_3d_physics var world_mask: int = 1
## The shape of the ground, on a floor with slopes. Heights are then measured
## from the ground and not from the origin. Null means level ground.
@export var ground: GroundHeights

var heights: PackedFloat32Array = PackedFloat32Array()
## 1 where enemies may stand, 0 elsewhere.
var walkable: PackedByteArray = PackedByteArray()
## 1 where there is deep water. It is never walkable.
var water: PackedByteArray = PackedByteArray()
## How much the ground rises along x and z for each meter, per cell. Both are 0
## where something stands on the ground. Empty without `ground`.
var slopes_x: PackedFloat32Array = PackedFloat32Array()
var slopes_z: PackedFloat32Array = PackedFloat32Array()
## 1 where the floor is the bare ground.
var bare: PackedByteArray = PackedByteArray()
var is_built: bool = false

var _query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
var _pending_areas: Array[AABB] = []
## Ticks left until each pending area is read again.
var _pending_waits: PackedInt32Array = PackedInt32Array()


## Samples every cell. Call from a physics tick, after the level has loaded.
func build() -> void:
	heights.resize(width * depth)
	walkable.resize(width * depth)
	water.resize(width * depth)
	bare.resize(width * depth)
	slopes_x.resize(width * depth)
	slopes_z.resize(width * depth)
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
	if bare[cell] == 1:
		return origin.y + ground.get_height(position)
	return heights[cell]


## The height for something that flies `above` meters over the ground. On a
## floor without slopes it stays at the height it has.
func glide(place: Vector3, above: float) -> float:
	if ground == null:
		return place.y
	return height_at(place) + above


## How far a place is above the floor under it.
func get_height_over(place: Vector3) -> float:
	return place.y - height_at(place)


func is_walkable_at(position: Vector3) -> bool:
	var cell: int = cell_at(position)
	return cell != -1 and is_built and walkable[cell] == 1


func is_water_at(position: Vector3) -> bool:
	var cell: int = cell_at(position)
	return cell != -1 and is_built and water[cell] == 1


## The middle of a cell, at floor height.
func get_cell_center(cell: int) -> Vector3:
	@warning_ignore("integer_division")
	var cell_z: int = cell / width
	return Vector3(origin.x + (cell % width + 0.5) * cell_size, heights[cell], origin.z + (cell_z + 0.5) * cell_size)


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
	_pending_waits.append(3)


## Called by HordeSim once per physics tick.
func process_pending() -> void:
	if _pending_areas.is_empty():
		return
	for n in _pending_waits.size():
		_pending_waits[n] -= 1
	var has_changed: bool = false
	while not _pending_areas.is_empty() and _pending_waits[0] <= 0:
		_resample_area(_pending_areas.pop_front())
		_pending_waits.remove_at(0)
		has_changed = true
	if has_changed:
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
	_query.collision_mask = world_mask

	var highest: float = -INF
	## The most that anything rises above the ground itself.
	var most_over: float = -INF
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
		_query.from = Vector3(sample_x, origin.y + 60.0, sample_z)
		_query.to = Vector3(sample_x, origin.y - 5.0, sample_z)
		var result: Dictionary = space.intersect_ray(_query)
		if result.is_empty():
			all_hit = false
		else:
			var place: Vector3 = result["position"]
			highest = maxf(highest, place.y)
			most_over = maxf(most_over, place.y - _get_ground(place))

	water[cell] = 0
	walkable[cell] = 0
	if not all_hit:
		heights[cell] = origin.y
		return
	heights[cell] = highest
	if highest - origin.y < min_walkable_height:
		water[cell] = 1
	elif most_over <= max_walkable_height:
		walkable[cell] = 1
	_note_slope(cell, Vector3(center_x, 0.0, center_z), most_over)


func _get_ground(place: Vector3) -> float:
	if ground == null:
		return origin.y
	return origin.y + ground.get_height(place)


func _note_slope(cell: int, center: Vector3, most_over: float) -> void:
	bare[cell] = 0
	slopes_x[cell] = 0.0
	slopes_z[cell] = 0.0
	if ground == null or water[cell] == 1 or absf(most_over) > _BARE_WITHIN:
		return
	bare[cell] = 1
	heights[cell] = _get_ground(center)
	var normal: Vector3 = ground.get_normal(center)
	slopes_x[cell] = -normal.x / normal.y
	slopes_z[cell] = -normal.z / normal.y
