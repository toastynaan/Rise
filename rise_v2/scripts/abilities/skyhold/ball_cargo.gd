class_name BallCargo
extends RefCounted
## Rising Ball: the light enemies that a flying LightningBall sweeps up. It
## carries them over the crowd until it hits a wall. Owned by the ball.

const _HEIGHT: float = 3.4
const _RING: float = 1.25
const _SPEED: float = 24.0

var most: int = 6

var _ball: LightningBall
var _bodies: LiftedBodies
var _turn: float = 0.0


func _init(ball: LightningBall, count: int) -> void:
	_ball = ball
	most = count
	_bodies = LiftedBodies.new(ball)


func size() -> int:
	return _bodies.size()


## Takes along whoever the ball touches.
func sweep(reach: float) -> void:
	if _bodies.size() < most:
		_bodies.take(_ball.global_position, reach, most - _bodies.size())


func carry(delta: float) -> void:
	_turn += delta * 2.2
	_bodies.carry(_find_slot, _SPEED)


func drop() -> void:
	_bodies.drop(_ball.hit.damage, _ball.hit.source)


## Adds the keys of everyone aboard, so that the ball leaves them alone.
func add_keys(skip: Dictionary) -> void:
	for id in _bodies.ids:
		skip[id] = true


## The ball does not cut through them either.
func spare_in(cuts: CutOnce) -> void:
	for id in _bodies.ids:
		cuts.spare(id)


func _find_slot(n: int, total: int) -> Vector3:
	var angle: float = _turn + TAU * n / total
	return _ball.global_position + Vector3(cos(angle) * _RING, _HEIGHT + 0.4 * (n % 2), sin(angle) * _RING)
