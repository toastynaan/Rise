extends RefCounted
## Where the balance bot goes on a large floor: from place to place, along
## the ways that WorldPaths finds. Used by tests/test_bot.gd.
##
## Walking over a place uses it, so the bot opens chests, wakes ghosts and
## touches altars. It does not stay at a shrine, and it opens the gates that
## its schools or its keys can open.

const _CLOSE: float = 4.0
## It gives up on a goal after this many seconds and picks the next.
const _PATIENCE: float = 40.0

var _paths: WorldPaths
var _map: WorldMap
var _player: PlayerController
var _way: PackedVector3Array = PackedVector3Array()
var _at: int = 0
var _spent: float = 0.0
var _seen: Array[Node] = []


func _init(player: PlayerController) -> void:
	_player = player
	_paths = WorldPaths.find(player)
	_map = WorldMap.find(player)


## The place to run to now. Call it every `delta` seconds.
func get_goal(delta: float) -> Vector3:
	_spent += delta
	if _at >= _way.size() or _spent > _PATIENCE:
		_choose()
	while _at < _way.size() and _way[_at].distance_to(_player.global_position) < _CLOSE:
		_at += 1
	if _at >= _way.size():
		return _player.global_position + Vector3.FORWARD
	return _way[mini(_at + 2, _way.size() - 1)]


func _choose() -> void:
	_spent = 0.0
	_at = 0
	var goals: Array[Node3D] = _get_goals()
	if goals.is_empty():
		_seen.clear()
		goals = _get_goals()
	for goal in goals:
		_seen.append(goal)
		_way = _paths.get_path_between(_player.global_position, goal.global_position)
		if not _way.is_empty() and _way[-1].distance_to(goal.global_position) < 8.0:
			return


## Every place it has not been to, nearest first.
func _get_goals() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for node in _player.get_tree().get_nodes_in_group(Chest.GROUP):
		result.append(node as Node3D)
	for place in _map.places:
		if not place.is_spent:
			result.append(place)
	for gate in _map.gates:
		if not gate.is_open and (gate.has_school() or _map.keys > 0):
			result.append(gate)
	result = result.filter(func(node: Node3D) -> bool: return node not in _seen)
	var from: Vector3 = _player.global_position
	result.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(from) < b.global_position.distance_to(from))
	return result
