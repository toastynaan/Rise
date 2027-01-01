class_name ParallelCuts
extends RefCounted
## Many straight cuts that all go the same way and land in one tick. Used
## by As One, where the whole army cuts at once.
##
##   var cuts: ParallelCuts = ParallelCuts.new(self, direction)
##   cuts.add(place, 8.0, 0.9, hit)
##   cuts.strike(3)   # no enemy takes more than three
##
## The swarm is walked once, not once per cut. A cut ends at a wall.

var direction: Vector3

var _source: Node
var _horde: HordeSim
var _starts: PackedVector3Array = PackedVector3Array()
var _lengths: PackedFloat32Array = PackedFloat32Array()
var _half_widths: PackedFloat32Array = PackedFloat32Array()
var _hits: Array[HitInfo] = []
## 1 for a cut that strike()'s limit does not count.
var _free: PackedByteArray = PackedByteArray()


func _init(source: Node, way: Vector3) -> void:
	_source = source
	_horde = HordeSim.find(source)
	direction = way


## A cut from `start`. With `is_free` it always lands, whatever the limit.
func add(start: Vector3, length: float, half_width: float, hit: HitInfo, is_free: bool = false) -> void:
	_starts.append(start)
	_lengths.append(_get_open_length(start, length))
	_half_widths.append(half_width)
	_hits.append(hit)
	_free.append(1 if is_free else 0)


## Every cut lands now. Each enemy takes `limit` of them at most.
func strike(limit: int) -> void:
	if _starts.is_empty():
		return
	var middle: Vector3 = Vector3.ZERO
	for n in _starts.size():
		middle += _starts[n] + direction * _lengths[n] * 0.5
	middle /= _starts.size()
	var radius: float = 0.0
	for n in _starts.size():
		radius = maxf(radius, middle.distance_to(_starts[n] + direction * _lengths[n] * 0.5) + _lengths[n] * 0.5 + _half_widths[n])
	for index in _horde.query_circle(middle, radius):
		for n in _find_cuts(_horde.get_agent_position(index), 0.0, limit):
			_horde.damage_agent(index, _hits[n], direction)
	for boss in Hits.get_big_enemies(_source):
		for n in _find_cuts(boss.global_position, boss.radius, limit):
			boss.take_hit(_hits[n], direction)


## The same cuts, from their far ends back.
func turn_round() -> void:
	_starts = get_ends()
	direction = -direction


func get_starts() -> PackedVector3Array:
	return _starts.duplicate()


func get_ends() -> PackedVector3Array:
	var ends: PackedVector3Array = PackedVector3Array()
	for n in _starts.size():
		ends.append(_starts[n] + direction * _lengths[n])
	return ends


## The cuts that reach a body at `place`.
func _find_cuts(place: Vector3, margin: float, limit: int) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	var counted: int = 0
	for n in _starts.size():
		var x: float = place.x - _starts[n].x
		var z: float = place.z - _starts[n].z
		var along: float = x * direction.x + z * direction.z
		if along < -margin or along > _lengths[n] + margin:
			continue
		if absf(x * direction.z - z * direction.x) > _half_widths[n] + margin:
			continue
		if _free[n] == 0:
			if counted >= limit:
				continue
			counted += 1
		found.append(n)
	return found


## How far a cut gets before it meets a wall.
func _get_open_length(start: Vector3, length: float) -> float:
	for step in range(1, ceili(length) + 1):
		var distance: float = minf(step, length)
		if not _horde.nav.is_walkable_at(start + direction * distance):
			return maxf(distance - 0.5, 0.5)
	return length
