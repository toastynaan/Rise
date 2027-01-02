class_name RallyFlight
extends RefCounted
## Rally, what Lightning Ball becomes with Countercurrent. The ball comes back to
## the player by itself and bounces off the barrier toward the thickest group,
## faster each time. While the barrier is Broken it flies past and turns around
## behind the player. LightningBall asks this once a tick where to fly.

const _SPEED_UP: float = 1.14
const _TOUCH: float = 1.15
const _SEEK: float = 14.0
const _GROUP: float = 2.5
const _BEYOND: float = 2.5
const _LEAST_OUT: float = 4.0
const _PAST: float = 5.0
const _TURN: float = 9.0
const _REST: float = 0.25

var bounces_left: int = 6

## Meters still to fly away from the player before it turns back.
var _out: float = 0.0
var _wait: float = 0.0


func _init(most: int) -> void:
	bounces_left = most


func is_over() -> bool:
	return bounces_left <= 0 and _out <= 0.0


func steer(ball: LightningBall, delta: float) -> void:
	_wait -= delta
	var player: PlayerController = ball.player
	var offset: Vector3 = RiftSpots.flat(player.global_position - ball.global_position)
	if _out > 0.0:
		_out -= ball.get_speed() * delta
		return
	if offset.length() > _TOUCH + ball.radius or _wait > 0.0:
		ball.turn_to(offset.normalized(), _TURN * delta)
		return
	_wait = _REST
	if not player.barrier.is_up():
		_out = _PAST
		return
	bounces_left -= 1
	var way: Vector3 = -offset.normalized()
	_out = _LEAST_OUT
	var group: Vector3 = Targeting.densest(ball, player.global_position, _SEEK, _GROUP)
	if Targeting.found(group) and RiftSpots.flat_distance(group, player.global_position) > 0.5:
		way = RiftSpots.flat(group - player.global_position).normalized()
		_out = maxf(RiftSpots.flat_distance(group, player.global_position) + _BEYOND, _LEAST_OUT)
	if way == Vector3.ZERO:
		way = player.get_facing_direction()
	ball.speed *= _SPEED_UP
	ball.fly(way)
	AegisFx.stamp(ball, player.global_position + way * 0.9, way, 1.1)
