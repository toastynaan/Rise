class_name GhostCargo
extends RefCounted
## Ghost Ball: the standing souls that a LightningBall gathers. They ride
## round it. Where it hits a wall, or ends, it sets them down again and
## their three seconds start over. Owned by the ball.

const _RING: float = 0.95
const _HEIGHT: float = 0.55
const _TURN: float = 3.4
const _SPREAD: float = 1.9
## It does not pick up what it has just set down.
const _REST: float = 0.8

var most: int = 6

var _ball: LightningBall
var _souls: Array[StandingSoul] = []
var _turn: float = 0.0
var _rest: float = 0.0


func _init(ball: LightningBall, count: int) -> void:
	_ball = ball
	most = count


func size() -> int:
	return _souls.size()


func carry(reach: float, delta: float) -> void:
	var standing: StandingSouls = SpiritStormRule.get_souls(_ball)
	if standing == null:
		_souls.clear()
		return
	_turn += _TURN * delta
	_rest -= delta
	if _rest <= 0.0 and _souls.size() < most:
		var soul: StandingSoul = standing.nearest(_ball.global_position, reach)
		if soul != null and not soul.is_walking():
			_gather(soul)
	for n in _souls.size():
		var angle: float = _turn + TAU * n / _souls.size()
		var spot: Vector3 = _ball.global_position + Vector3(cos(angle) * _RING, _HEIGHT, sin(angle) * _RING)
		_souls[n].place = _souls[n].place.lerp(spot, minf(14.0 * delta, 1.0))
		_souls[n].yaw = -angle


## Sets them down around the ball. `is_ending` when the ball leaves the tree:
## then nothing may be added to it.
func drop(is_ending: bool = false) -> void:
	if _souls.is_empty() or not _ball.is_inside_tree():
		return
	_rest = _REST
	var horde: HordeSim = HordeSim.find(_ball)
	for n in _souls.size():
		var soul: StandingSoul = _souls[n]
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _souls.size()) * _SPREAD
		var spot: Vector3 = _ball.global_position + way
		if horde == null or not horde.nav.is_walkable_at(spot):
			spot = _ball.global_position
		soul.is_carried = false
		soul.left = StandingSouls.STAND_TIME
		soul.age = 0.0
		if horde != null:
			soul.place = RiftSpots.on_floor(horde, spot)
		soul.before = soul.place
		soul.glow = 1.0
	if not is_ending:
		SoulFx.ring(_ball, _ball.global_position, _SPREAD + 0.6)
	_souls.clear()


func _gather(soul: StandingSoul) -> void:
	soul.is_carried = true
	soul.is_tied = false
	soul.goal = Vector3.INF
	_souls.append(soul)
	LightningBolts.draw(_ball, _ball.global_position + Vector3.UP, soul.place + Vector3.UP, 0.2, 0.2, 0.2, StandingSouls.TINT)
