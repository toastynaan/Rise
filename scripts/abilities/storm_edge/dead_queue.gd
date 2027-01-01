class_name DeadQueue
extends Node
## Dead Queue: a hanging Cross Slash is a trap. The first enemy to walk into
## the crossing is cut, and the cut runs back through those lined up behind
## it, one after the other. "Behind" is away from the player.
##
##   DeadQueue.spring(self, center, radius, 5, make_cut, inside)
##
## `inside` holds the keys of enemies that stood there from the start. They
## do not set it off. False when nobody has walked in. Made by CrossCut.

const _STEP_TICKS: int = 3
const _REACH: float = 3.4
## How far off the line somebody may stand: the cosine of the angle.
const _IN_LINE: float = 0.55
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)

var _make_cut: Callable
var _left: int = 5
var _way: Vector3
var _at: Vector3
var _struck: Dictionary = {}
var _wait: int = 0


static func spring(source: Node, center: Vector3, radius: float, most: int, make_cut: Callable, inside: Dictionary) -> bool:
	var player: PlayerController = PlayerController.find(source)
	var first: Foe = LightningTargets.nearest(source, center, radius, inside)
	if first == null or player == null:
		return false
	var queue: DeadQueue = DeadQueue.new()
	queue._make_cut = make_cut
	queue._left = most
	queue._way = first.get_position() - player.global_position
	queue._way.y = 0.0
	if queue._way.length_squared() < 0.01:
		queue._way = -player.get_facing_direction()
	queue._way = queue._way.normalized()
	queue._at = first.get_position() - queue._way * 1.4
	Level.of(source).add_child(queue)
	SteelSparks.glint(source, center + _CHEST, 1.6, 5.0)
	queue._cut(first)
	return true


func _physics_process(_delta: float) -> void:
	_wait -= 1
	if _wait > 0:
		return
	if _left <= 0 or not _make_cut.is_valid():
		queue_free()
		return
	var next: Foe = _find_next()
	if next == null:
		queue_free()
		return
	_cut(next)


## The nearest one that stands in line behind the last.
func _find_next() -> Foe:
	var best: Foe = null
	var best_distance: float = INF
	for foe in LightningTargets.around(self, _at, _REACH):
		var offset: Vector3 = foe.get_position() - _at
		offset.y = 0.0
		var distance: float = offset.length()
		if _struck.has(foe.get_key()) or distance >= best_distance or offset.dot(_way) < distance * _IN_LINE:
			continue
		best = foe
		best_distance = distance
	return best


func _cut(foe: Foe) -> void:
	_wait = _STEP_TICKS
	_left -= 1
	_struck[foe.get_key()] = true
	var to: Vector3 = foe.get_position()
	var way: Vector3 = to - _at
	way.y = 0.0
	way = way.normalized() if way.length_squared() > 0.01 else _way
	var hit: HitInfo = _make_cut.call()
	foe.strike(hit, way)
	var length: float = maxf(_at.distance_to(to), 0.5) + 1.8
	SlashFlash.along(Level.of(self), (_at + to) * 0.5 + _CHEST, way, length, 0.13, Schools.School.LIGHTNING)
	LightningBolts.draw(self, _at + _CHEST, to + _CHEST, 0.3, 0.3, 0.2, StormSteel.TINT)
	SearingEdgeRule.leave(self, _at + _CHEST, to + _CHEST, hit)
	Sfx.play(&"slash", -5.0)
	_at = to
