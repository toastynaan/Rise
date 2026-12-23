class_name CraneFlight
extends RefCounted
## How the player moves in the White Crane Fusion: an arc from one enemy to
## the next, or two seconds on top of The Perch. WhiteCraneRule decides when,
## and PlayerController gets the velocity through it.
##
##   flight.start(target, 0.9)      an arc that ends 0.9 m over the target
##   flight.stand_on(perch)         onto a pillar until its time is up
##   flight.stop()                  the player falls and walks as always
##   velocity = flight.steer(velocity, delta)

enum State { FREE, FLY, PERCH }

const _SPEED: float = 11.5
const _GRAVITY: float = 28.0
const _SHORTEST_TIME: float = 0.42
const _LEAST_LIFT: float = 5.0
const _PULL: float = 14.0
const _FASTEST_PULL: float = 15.0

var state: State = State.FREE
var way: Vector3 = Vector3.FORWARD
var perch: Perch

var _player: PlayerController
var _speed: float = _SPEED
## The upward speed of an arc that begins this tick.
var _lift: float = 0.0
var _stand_left: float = 0.0


func _init(player: PlayerController) -> void:
	_player = player


func start(target: Vector3, over: float) -> void:
	var here: Vector3 = _player.global_position
	var gap: Vector3 = RiftSpots.flat(target - here)
	way = gap.normalized()
	var time: float = maxf(gap.length() / _SPEED, _SHORTEST_TIME)
	_speed = gap.length() / time
	_lift = maxf((target.y + over - here.y) / time + 0.5 * _GRAVITY * time, _LEAST_LIFT)
	state = State.FLY


func stand_on(pillar: Perch) -> void:
	perch = pillar
	_stand_left = pillar.stand_time
	state = State.PERCH
	pillar.use()


## The pillar under a player who is taken off it cracks too.
func stop() -> void:
	if state == State.PERCH and is_instance_valid(perch):
		perch.crack()
	state = State.FREE
	_lift = 0.0


## True until the arc has left the floor or the last enemy.
func is_rising() -> bool:
	return state == State.FLY and (_lift > 0.0 or _player.velocity.y > 0.0)


## True when the time on the pillar is over, or the pillar is gone.
func has_stood_enough() -> bool:
	return _stand_left <= 0.0 or not is_instance_valid(perch) or not perch.is_standing()


func leave_perch() -> void:
	_stand_left = 0.0


func steer(velocity: Vector3, delta: float) -> Vector3:
	if state == State.PERCH:
		_stand_left -= delta
		if not is_instance_valid(perch):
			return Vector3.ZERO
		return ((perch.get_top() - _player.global_position) * _PULL).limit_length(_FASTEST_PULL)
	if state != State.FLY:
		return velocity
	(_player.get_node("VisualRoot") as PlayerFacing).turn_toward(way, delta)
	var up: float = velocity.y
	if _lift > 0.0:
		up = _lift
		_lift = 0.0
	return Vector3(way.x * _speed, up, way.z * _speed)
