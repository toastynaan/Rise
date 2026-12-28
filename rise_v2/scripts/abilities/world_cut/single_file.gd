class_name SingleFile
extends Node
## Single File: Spatial Collapse folds its group into a line that points at
## the player. While the line holds, every cut that lands on one of them
## lands on all of them.
##
##   SingleFile.find_way(center, player)            the way the line runs
##   SingleFile.pack(rift, indices, center, ...)    folds them into it
##   SingleFile.share_cuts(self, serials, 1.0)      spreads cuts for a second
##
## A shared cut is a side effect. At most ten cuts a second are shared.

const HOLD: float = 1.0
const _SPACING: float = 0.42
const _ROW_GAP: float = 0.5
## The most that stand behind one another. More of them make a second row.
const _DEPTH: int = 24
## The first in line stands this far from the player.
const _FROM_PLAYER: float = 2.4
const _CUTS_PER_SECOND: int = 10
const _MOST: int = 60
## Ticks between a cut and its echo, so that a wave can fly down the line.
const _DELAY: int = 6

## Cuts that were shared since the level began.
static var shared_count: int = 0

var _serials: Array[int] = []
var _time_left: float = 0.0
var _horde: HordeSim
var _limit: PerSecond = PerSecond.new(_CUTS_PER_SECOND)
## By hit: the serials it reached by itself, and the ticks left.
var _struck: Dictionary = {}
var _waits: Dictionary = {}
var _ways: Dictionary = {}
var _front: Vector3
var _back: Vector3


## From the player through the group.
static func find_way(center: Vector3, player: PlayerController) -> Vector3:
	var way: Vector3 = RiftSpots.flat(center - player.global_position)
	return way.normalized() if way.length_squared() > 0.04 else player.get_facing_direction()


static func get_length(count: int) -> float:
	return mini(count, _DEPTH) * _SPACING


## Where the line begins, seen from the player.
static func find_front(center: Vector3, way: Vector3, count: int, player: PlayerController) -> Vector3:
	var distance: float = RiftSpots.flat_distance(center, player.global_position)
	var front: float = maxf(distance - get_length(count) * 0.5, minf(_FROM_PLAYER, distance))
	return center - way * (distance - front)


## Folds them into the line, the nearest first. Returns their serials.
static func pack(rift: RiftRules, horde: HordeSim, indices: PackedInt32Array, front: Vector3, way: Vector3, hold: float) -> Array[int]:
	var order: Array[Vector2] = []
	for index in indices:
		order.append(Vector2((horde.agents.positions[index] - front).dot(way), index))
	order.sort()
	var side: Vector3 = way.cross(Vector3.UP)
	var rows: int = ceili(float(order.size()) / _DEPTH)
	var serials: Array[int] = []
	for entry in order:
		var row: int = serials.size() % rows
		@warning_ignore("integer_division")
		var step: int = serials.size() / rows
		var place: Vector3 = front + way * step * _SPACING + side * (row - (rows - 1) * 0.5) * _ROW_GAP
		if rift.fold(int(entry.y), place, hold):
			serials.append(horde.agents.serials[int(entry.y)])
	return serials


static func share_cuts(source: Node, serials: Array[int], front: Vector3, back: Vector3, seconds: float) -> void:
	var file: SingleFile = SingleFile.new()
	file._serials = serials
	file._front = front
	file._back = back
	file._time_left = seconds
	Level.of(source).add_child(file)


func _ready() -> void:
	_horde = HordeSim.find(self)
	_horde.status.rift.hit_listeners.append(_on_hit)


func _exit_tree() -> void:
	if is_instance_valid(_horde) and _horde.status != null:
		_horde.status.rift.hit_listeners.erase(_on_hit)


func _on_hit(index: int, hit: HitInfo) -> void:
	var serial: int = _horde.agents.serials[index]
	if hit.kind != HitInfo.Kind.CUT or serial not in _serials:
		return
	if not _struck.has(hit):
		if _time_left <= 0.0 or not _limit.claim():
			return
		_struck[hit] = {}
		_waits[hit] = _DELAY
		_ways[hit] = _horde.status.rift.hit_way
	_struck[hit][serial] = true


func _physics_process(delta: float) -> void:
	_time_left -= delta
	for hit: HitInfo in _waits.keys():
		_waits[hit] -= 1
		if _waits[hit] == 0:
			_share(hit)
	if _time_left <= 0.0 and not _waits.values().any(func(left: int) -> bool: return left > 0):
		queue_free()


func _share(hit: HitInfo) -> void:
	var echo: HitInfo = PortalShots.copy_hit(hit, 1.0)
	echo.is_secondary = true
	echo.strikes_twice = false
	echo.strikes_back = false
	var struck: Dictionary = _struck[hit]
	var count: int = 0
	for serial in _serials:
		var index: int = _horde.agents.find(serial)
		if index != -1 and not struck.has(serial) and count < _MOST:
			_horde.damage_agent(index, echo, _ways[hit])
			count += 1
	if count > 0:
		shared_count += 1
		var lift: Vector3 = Vector3.UP * randf_range(0.7, 1.4)
		SlashFlash.along(Level.of(self), (_front + _back) * 0.5 + lift, _back - _front, _front.distance_to(_back) + 2.0, 0.07, Schools.School.VOID)
