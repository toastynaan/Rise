extends RefCounted
## How the balance bot moves when it plays like a person: it runs away
## from crowds and bosses, keeps to open ground and circles the hall.
##
## Used by tests/test_bot.gd. Call pick_direction() a few times a second
## and point the bot that way.
##
## Every direction of a ring around the bot gets a score. Enemies close
## along it count against it. Open floor, the lap and the way the bot is
## already heading count for it.

const _DIRECTIONS: int = 16
## How far along a direction the bot looks for a crowd, near and far.
const _NEAR: float = 2.5
const _FAR: float = 6.0
const _NEAR_RADIUS: float = 2.5
const _FAR_RADIUS: float = 3.5
const _OPEN_DISTANCE: float = 8.0
const _BOSS_RANGE: float = 7.0

var _horde: HordeSim
var _tree_node: Node
var _heading: Vector3 = Vector3.FORWARD


func _init(horde: HordeSim, any_node: Node) -> void:
	_horde = horde
	_tree_node = any_node


## The flat direction to run in from `position`. `goal` is where the bot
## would like to end up when nothing is in the way.
func pick_direction(position: Vector3, goal: Vector3) -> Vector3:
	var wanted: Vector3 = goal - position
	wanted.y = 0.0
	wanted = wanted.normalized()
	var best: Vector3 = _heading
	var best_score: float = -INF
	for n in _DIRECTIONS:
		var angle: float = TAU * n / _DIRECTIONS
		var direction: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var score: float = _score(position, direction) + direction.dot(wanted) * 1.5 + direction.dot(_heading)
		if score > best_score:
			best_score = score
			best = direction
	_heading = best
	return best


## How many enemies are close to `position`: a measure of how crowded
## the bot is.
func count_near(position: Vector3, radius: float) -> int:
	var count: int = 0
	for index in _horde.query_circle(position, radius):
		# A numb enemy is a gap in the ring. See ShockRules.
		if not _horde.status.shock.is_open(index):
			count += 1
	return count


func _score(position: Vector3, direction: Vector3) -> float:
	var nav: NavGrid = _horde.nav
	var near: Vector3 = position + direction * _NEAR
	if not nav.is_walkable_at(near) or not nav.has_clear_line(position, near):
		return -1000.0
	var far: Vector3 = position + direction * _FAR
	var score: float = 0.0
	score -= count_near(near, _NEAR_RADIUS) * 3.0
	score -= count_near(far, _FAR_RADIUS)
	if nav.has_clear_line(position, position + direction * _OPEN_DISTANCE):
		score += 2.0
	for enemy in Hits.get_big_enemies(_tree_node):
		var offset: Vector3 = enemy.global_position - position
		offset.y = 0.0
		if offset.length() < _BOSS_RANGE:
			score -= direction.dot(offset.normalized()) * 12.0
	return score
