class_name SpiritWolf
extends Node3D
## The Spirit of Winter: one great white wolf on the far side of the crowd.
## It is not a summon. Nobody sees it, and nothing hurts it.
##
##   SpiritWolf.find(self)                     the wolf, or null
##   SpiritWolf.call_to(player, place)         one comes. `is_pale` for one
##                                             that is there for a howl only
##   wolf.feed()                               its time starts again and it grows
##   wolf.howl(hit)                            it stops and howls at the player
##   wolf.carry()                              it bounds to the player and bears
##                                             them. See Winter Ride
##   wolf.snap()                               its jaws close on something
##
## WolfTrail finds where it runs, WolfHunt whom it takes, WolfView draws it.

enum State { PROWL, LEAP, HOWL, BOUND, CARRY, GO }

const SOURCE: StringName = &"spirit_of_winter"
const STAY: float = 15.0
const MOST_SIZE: float = 3.0
const _GROUP: String = "spirit_wolf"
const _GROW: float = 0.1
const _RIDE_SIZE: float = 1.3
const _LEAP_EVERY: float = 2.0
const _LEAP_TIME: float = 0.42
const _BOUND_TIME: float = 0.4
const _HOWL_TIME: float = 1.0
const _HOWL_AT: float = 0.3
const _TOUCH_TICKS: int = 6

var player: PlayerController
var is_pale: bool = false
## Goes when what it came for is done.
var is_guest: bool = false
var state: State = State.PROWL
var size: float = 1.0
var size_goal: float = 1.0
var time_left: float = STAY
var place: Vector3
var velocity: Vector3 = Vector3.ZERO
## Which way it looks.
var heading: Vector3 = Vector3.FORWARD
## Counted for tests.
var leaps: int = 0

var _before: Vector3
var _age: float = 0.0
var _state_age: float = 0.0
var _leap_wait: float = 0.8
var _from: Vector3
var _foe: Foe
var _howl_hit: HitInfo
var _has_howled: bool = false
var _snap_left: float = 0.0
var _pose: WolfView.Pose = WolfView.Pose.new()
var _trail: WolfTrail = WolfTrail.new()
var _horde: HordeSim


static func find(source: Node) -> SpiritWolf:
	return source.get_tree().get_first_node_in_group(_GROUP) as SpiritWolf


static func call_to(for_player: PlayerController, at: Vector3, comes_pale: bool = false) -> SpiritWolf:
	var wolf: SpiritWolf = SpiritWolf.new()
	wolf.player = for_player
	wolf.is_pale = comes_pale
	wolf.is_guest = comes_pale
	wolf.place = at
	if not comes_pale:
		wolf.add_to_group(_GROUP)
	Level.of(for_player).add_child(wolf)
	return wolf


## Its hit. A side effect, like all it does.
static func make_hit(for_player: PlayerController, damage: float, force: float) -> HitInfo:
	var hit: HitInfo = for_player.offense.make_hit(HitInfo.Kind.BLUNT, damage, force, Schools.School.FROST)
	hit.source = SOURCE
	hit.is_secondary = true
	return hit


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_trail.start(player, _horde)
	_before = place
	heading = RiftSpots.flat(player.global_position - place).normalized()
	_pose.strength = 0.0
	_pose.pale = 1.0 if is_pale else 0.0
	FrostFx.burst(self, place, 2.0)
	Sfx.play(&"spell", -6.0)


func feed() -> void:
	time_left = STAY
	size_goal = minf(size_goal + _GROW, MOST_SIZE)


func howl(hit: HitInfo) -> void:
	_howl_hit = hit


func carry() -> void:
	_enter(State.BOUND)


func is_carrying() -> bool:
	return state == State.CARRY


## The end of a ride.
func let_go() -> void:
	velocity = heading * 12.0
	_enter(State.GO if is_guest else State.PROWL)
	time_left = maxf(time_left, 5.0)


func snap() -> void:
	_snap_left = 0.25


## Where its teeth are.
func get_mouth() -> Vector3:
	return place + heading * 1.4 * size + Vector3.UP * 1.55 * size


## How far beside it others feel it, in meters.
func get_reach() -> float:
	return 1.0 + 0.55 * size


func _enter(next: State) -> void:
	state = next
	_state_age = 0.0
	_from = place


func _physics_process(delta: float) -> void:
	_age += delta
	_state_age += delta
	_snap_left -= delta
	_before = place
	size = move_toward(size, minf(size_goal, _RIDE_SIZE) if state in [State.BOUND, State.CARRY] else size_goal, 1.6 * delta)
	if state not in [State.BOUND, State.CARRY, State.GO]:
		time_left -= delta
		if time_left <= 0.0 and state == State.PROWL and _howl_hit == null:
			_enter(State.GO)
	match state:
		State.PROWL:
			_prowl(delta)
		State.LEAP:
			_leap()
		State.HOWL:
			_stand_and_howl(delta)
		State.BOUND:
			_bound()
		State.CARRY:
			place = player.global_position
			velocity = player.velocity
		State.GO:
			velocity = velocity.lerp(heading * 12.0, 3.0 * delta)
			place = _trail.step(place, velocity, delta)
			if _state_age > 0.6:
				queue_free()
	var way: Vector3 = RiftSpots.flat(velocity)
	if state != State.HOWL and way.length() > 1.0:
		heading = heading.slerp(way.normalized(), minf(10.0 * delta, 1.0)).normalized() if heading.dot(way.normalized()) > -0.98 else way.normalized().rotated(Vector3.UP, 0.4)
	if not is_pale and Engine.get_physics_frames() % _TOUCH_TICKS == 0 and state != State.GO:
		WolfHunt.touch(self)


# --- What it does -----------------------------------------------------------

func _prowl(delta: float) -> void:
	if _howl_hit != null:
		_has_howled = false
		_enter(State.HOWL)
		return
	velocity = _trail.get_velocity(place, velocity, size, delta)
	place = _trail.step(place, velocity, delta)
	_leap_wait -= delta
	if _leap_wait > 0.0 or is_pale:
		return
	_foe = WolfHunt.find_prey(self)
	if _foe == null:
		# It looks again soon.
		_leap_wait = 0.2
		return
	_leap_wait = _LEAP_EVERY
	_enter(State.LEAP)
	Sfx.play(&"dash", -10.0)


func _leap() -> void:
	var share: float = minf(_state_age / _LEAP_TIME, 1.0)
	var goal: Vector3 = _foe.get_position()
	if share < 1.0:
		_fly(goal, share, 0.9 + 0.45 * size)
		return
	place = goal
	velocity = heading * 11.0
	leaps += 1
	_enter(State.PROWL)
	snap()
	WolfHunt.land(self, _foe)
	FrostFx.burst(self, goal, 0.8 + 0.7 * size)
	GameEvents.camera_shake_requested.emit(0.05 + 0.05 * size)
	Sfx.play(&"cleave", -8.0)


func _bound() -> void:
	var share: float = minf(_state_age / _BOUND_TIME, 1.0)
	_fly(player.global_position, share, 2.4)
	if share >= 1.0:
		_enter(State.CARRY)
		FrostFx.burst(self, place, 2.2)


func _fly(goal: Vector3, share: float, high: float) -> void:
	var next: Vector3 = _from.lerp(goal, share) + Vector3.UP * 4.0 * high * share * (1.0 - share)
	velocity = (next - place) * Engine.physics_ticks_per_second
	place = next


func _stand_and_howl(delta: float) -> void:
	velocity = velocity.lerp(Vector3.ZERO, minf(12.0 * delta, 1.0))
	place = _trail.step(place, velocity, delta)
	var way: Vector3 = RiftSpots.flat(player.global_position - place).normalized()
	heading = heading.slerp(way, minf(14.0 * delta, 1.0)).normalized() if heading.dot(way) > -0.98 else way.rotated(Vector3.UP, 0.4)
	if not _has_howled and _state_age >= _HOWL_AT:
		_has_howled = true
		HowlWave.send(player, place, way, 0.7 * size, _howl_hit)
	if _state_age >= _HOWL_TIME:
		_howl_hit = null
		_enter(State.GO if is_guest else State.PROWL)


# --- Drawing ----------------------------------------------------------------

func _process(delta: float) -> void:
	var at: Vector3 = _before.lerp(place, Engine.get_physics_interpolation_fraction())
	var seen: float = 0.62 if is_pale else 1.0
	if state == State.CARRY:
		at = player.get_global_transform_interpolated().origin
	else:
		seen *= lerpf(0.06, 1.0, ClearView.get_room(self, at + Vector3.UP * size, 0.9 * size, 2.1 * size + 0.6))
	if state == State.GO:
		seen *= 1.0 - _state_age / 0.6
	var is_howling: bool = state == State.HOWL and _state_age > 0.12
	_pose.strength = move_toward(_pose.strength, seen, delta * 3.5)
	_pose.head = lerpf(_pose.head, 1.0 if is_howling else 0.0, minf(11.0 * delta, 1.0))
	_pose.jaw = lerpf(_pose.jaw, 1.0 if is_howling or state == State.LEAP or _snap_left > 0.12 else 0.12, minf(18.0 * delta, 1.0))
	_pose.move(velocity, size, state in [State.LEAP, State.BOUND], delta)
	WolfView.of(self).add(at, atan2(-heading.x, -heading.z), size, _pose)
