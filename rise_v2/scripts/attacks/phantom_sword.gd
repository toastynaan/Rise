class_name PhantomSword
extends Node3D
## A see-through sword that appears beside an enemy and stabs it.
##
## Phantom Blades keeps a few of these and uses them again and again:
##   stab()   it appears at one place and thrusts through another
##   drop()   it falls from above and pins what it hits to the floor
##   hang()   it waits in the air and drops on whoever walks beneath
##
## `finished` is sent when a stab or drop has landed, with its place and
## the way it was going. The sword itself fades a moment later.

signal finished(sword: PhantomSword, place: Vector3, direction: Vector3)

enum State { IDLE, THRUST, DROP, HANG, STUCK }

const _APPEAR_TIME: float = 0.09
const _THRUST_TIME: float = 0.09
const _THRUST_LENGTH: float = 2.6
const _DROP_HEIGHT: float = 3.4
const _HANG_HEIGHT: float = 2.9
const _HANG_TIME: float = 2.0
const _HANG_LOOK_TICKS: int = 5
const _STUCK_TIME: float = 0.16
const _SIZE: float = 1.35

var state: State = State.IDLE

var _time: float = 0.0
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _direction: Vector3 = Vector3.FORWARD
var _hit: HitInfo
var _half_width: float = 0.7
var _pin_time: float = 0.0
var _sword: MeshInstance3D


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sword = SwordMesh.make_phantom()
	add_child(_sword)
	_rest()


## True while it is on its way to an enemy.
func is_stabbing() -> bool:
	return state == State.THRUST or state == State.DROP


func is_idle() -> bool:
	return state == State.IDLE


## Appears `direction` before `target` and thrusts through it.
func stab(target: Vector3, direction: Vector3, half_width: float, hit: HitInfo) -> void:
	_direction = direction
	_from = target - direction * _THRUST_LENGTH * 0.62 + Vector3.UP * 1.15
	_to = _from + direction * _THRUST_LENGTH
	_begin(State.THRUST, half_width, hit, 0.0)


## Falls on `target`. Normal enemies it does not kill are pinned.
func drop(target: Vector3, half_width: float, hit: HitInfo, pin_time: float) -> void:
	_direction = Vector3.DOWN
	_from = target + Vector3.UP * _DROP_HEIGHT
	_to = target + Vector3.UP * 0.75
	_begin(State.DROP, half_width, hit, pin_time)


## Waits above `place` for an enemy to walk under it.
func hang(place: Vector3, half_width: float, hit: HitInfo) -> void:
	_direction = Vector3.DOWN
	_from = place + Vector3.UP * _HANG_HEIGHT
	_begin(State.HANG, half_width, hit, 0.0)
	_time = _HANG_TIME
	_show_at(_from, 1.0)


func _begin(new_state: State, half_width: float, hit: HitInfo, pin_time: float) -> void:
	state = new_state
	_half_width = half_width
	_hit = hit
	_pin_time = pin_time
	_time = _APPEAR_TIME + _THRUST_TIME
	visible = true
	set_physics_process(true)
	_show_at(_from, 0.2)


func _physics_process(delta: float) -> void:
	_time -= delta
	match state:
		State.THRUST, State.DROP:
			if _time > _THRUST_TIME:
				# It takes shape and draws back a little.
				var shape: float = 1.0 - (_time - _THRUST_TIME) / _APPEAR_TIME
				_show_at(_from - _direction * 0.4 * shape, 0.2 + 0.8 * shape)
			elif _time > 0.0:
				_show_at(_from.lerp(_to, 1.0 - _time / _THRUST_TIME), 1.0)
			else:
				_show_at(_to, 1.0)
				_land()
		State.HANG:
			_wait_for_prey()
		State.STUCK:
			_sword.scale = Vector3(1.0, 1.0, 1.0) * _SIZE * clampf(_time / _STUCK_TIME, 0.05, 1.0)
			if _time <= 0.0:
				_rest()


func _land() -> void:
	var was_drop: bool = state == State.DROP
	state = State.STUCK
	_time = _STUCK_TIME
	var level: Node = Level.of(self)
	if was_drop:
		_time += _pin_time
		var foot: Vector3 = _to - Vector3.UP * 0.75
		Hits.circle(self, foot, _half_width, _hit)
		_pin(foot)
		SteelSparks.fire(self, foot + Vector3.UP * 0.1, Vector3.UP)
		SlashFlash.along(level, _to + Vector3.UP * 0.8, Vector3.UP, 2.6)
		finished.emit(self, foot, _direction)
		return
	var flat: Vector3 = Vector3.UP * 1.15
	Hits.strip(self, _from - flat, _to - flat, _half_width, _hit, _direction)
	SlashFlash.along(level, (_from + _to) * 0.5, _direction, _THRUST_LENGTH * 1.2)
	finished.emit(self, _to - flat, _direction)


func _pin(foot: Vector3) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or _pin_time <= 0.0:
		return
	for index in horde.query_circle(foot, _half_width):
		if not horde.is_agent_heavy(index):
			horde.bodies.hold(index, _pin_time)


func _wait_for_prey() -> void:
	_sword.position.y = sin(_time * 5.0) * 0.06
	if _time <= 0.0:
		state = State.STUCK
		_time = _STUCK_TIME
		return
	if Engine.get_physics_frames() % _HANG_LOOK_TICKS != 0:
		return
	var floor_place: Vector3 = _from - Vector3.UP * _HANG_HEIGHT
	var prey: Vector3 = Targeting.nearest_touching(self, floor_place, _half_width + 0.3)
	if Targeting.found(prey):
		var above: Vector3 = _from
		drop(prey, _half_width, _hit, 0.0)
		_from = above
		_time = _THRUST_TIME


func _rest() -> void:
	state = State.IDLE
	visible = false
	set_physics_process(false)


func _show_at(place: Vector3, size: float) -> void:
	var up: Vector3 = Vector3.UP
	if absf(_direction.y) > 0.9:
		up = Vector3.FORWARD
	look_at_from_position(place, place + _direction, up)
	_sword.position = Vector3.ZERO
	_sword.scale = Vector3.ONE * _SIZE * size
