class_name BlackMoons
extends Node3D
## The Black Moons of Void Orb. Each circles wide around the player and
## swallows normal enemies. A full one flies at the toughest enemy and
## implodes with all of them inside.
##
## With Eclipse there are two, on opposite sides. When both are full they
## meet above the thickest group, and for three seconds everything normal
## around is folded into the dark between them. Then it goes off.
##
## Made by the Void Orb ability as its own child. It sets the values.

enum Phase { CIRCLING, FLYING, MEETING, OPEN }

const FULL: int = 20
## The circle swings between these, so that it cuts through a crowd that has
## packed itself around the player as well.
const _NEAREST: float = 2.4
const _FURTHEST: float = 7.4
const _SWING: float = 0.9
const _TURN: float = 1.15
const _TOUCH: float = 1.3
const _PER_TICK: int = 2
## A moon that finds nobody more flies with what it has.
const _LONGEST: float = 16.0
const _LEAST: int = 5
const _SPEED: float = 17.0
const _REACH: float = 20.0
const _BLAST: float = 3.4
const _BODY_SHARE: float = 0.05
const _REST: float = 2.5
const _ECLIPSE_WAIT: float = 30.0
const _ECLIPSE_TIME: float = 3.0
const _ECLIPSE_REACH: float = 12.0
const _ECLIPSE_HEIGHT: float = 4.6
const _ECLIPSE_SIZE: float = 2.1
const _ECLIPSE_PULL: float = 15.0
const _ECLIPSE_MOUTH: float = 2.6
const _ECLIPSE_ROOM: int = 60
const _ECLIPSE_HARM: float = 2.5


class Moon:
	var store: RiftStore
	var look: MeshInstance3D
	var phase: Phase = Phase.CIRCLING
	var angle: float = 0.0
	var place: Vector3
	var target: Foe
	var age: float = 0.0
	var rest: float = 0.0


var player: PlayerController
## Dealt when a moon goes off.
var hit: HitInfo
var has_eclipse: bool = false

var _moons: Array[Moon] = []
var _horde: HordeSim
var _eclipse_wait: float = 4.0
var _swing_time: float = 0.0
var _eclipse_left: float = 0.0
var _center: Vector3
var _swallowed: int = 0
var _floor: MeshInstance3D


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)


func _exit_tree() -> void:
	for moon in _moons:
		moon.store.let_out(moon.place)
	_moons.clear()


func is_eclipse_open() -> bool:
	return _eclipse_left > 0.0


## Bodies inside all moons together.
func count_held() -> int:
	var total: int = 0
	for moon in _moons:
		total += moon.store.get_count()
	return total


func _physics_process(delta: float) -> void:
	if _horde == null or not _horde.is_running():
		return
	while _moons.size() < (2 if has_eclipse else 1):
		_add_moon()
	_eclipse_wait -= delta
	if _eclipse_left > 0.0:
		_run_eclipse(delta)
		return
	for moon in _moons:
		match moon.phase:
			Phase.CIRCLING:
				_circle(moon, delta)
			Phase.FLYING:
				_fly(moon, delta)
			Phase.MEETING:
				_meet(moon, delta)
	if has_eclipse and _eclipse_wait <= 0.0:
		_try_eclipse()


func _process(_delta: float) -> void:
	for moon in _moons:
		moon.look.global_position = moon.place
		var size: float = 0.42 + 0.36 * minf(float(moon.store.get_count()) / FULL, 1.0)
		if moon.phase == Phase.OPEN:
			size = _ECLIPSE_SIZE * clampf(minf(_eclipse_left / 0.25, (_ECLIPSE_TIME - _eclipse_left) / 0.4), 0.15, 1.0)
		# It never stands before the camera at full size.
		size *= lerpf(0.35, 1.0, ClearView.get_room(self, moon.place, 0.8, 2.4))
		moon.look.scale = Vector3.ONE * size
		moon.look.visible = moon.rest <= 0.0


func _add_moon() -> void:
	var moon: Moon = Moon.new()
	moon.store = RiftStore.new(_horde)
	moon.look = VoidLook.make_ball(1.15)
	moon.angle = _moons[0].angle + PI if not _moons.is_empty() else randf() * TAU
	moon.place = player.global_position + Vector3.UP
	add_child(moon.look)
	_moons.append(moon)


func _circle(moon: Moon, delta: float) -> void:
	moon.angle = wrapf(moon.angle + _TURN * delta, 0.0, TAU)
	_swing_time += delta / _moons.size()
	var radius: float = lerpf(_NEAREST, _FURTHEST, 0.5 + 0.5 * cos(_swing_time * _SWING))
	var spot: Vector3 = player.global_position + Vector3(cos(moon.angle), 0.0, sin(moon.angle)) * radius
	spot.y = lerpf(moon.place.y, _horde.nav.height_at(spot) + 1.25, 0.15)
	moon.place = spot
	if moon.rest > 0.0:
		moon.rest -= delta
		return
	moon.age += delta
	var taken: int = 0
	for index in _horde.query_circle(moon.place, _TOUCH):
		if moon.store.get_count() >= FULL or taken >= _PER_TICK:
			break
		var from: Vector3 = _horde.agents.positions[index]
		if moon.store.take(index):
			taken += 1
			VoidFx.mark(self, from)
	if _is_ready(moon) and not (has_eclipse and _eclipse_wait <= 0.0):
		var found: Array[Foe] = Foe.toughest(self, player.global_position, _REACH, 1)
		if not found.is_empty():
			moon.target = found[0]
			moon.phase = Phase.FLYING
			moon.age = 0.0


func _is_ready(moon: Moon) -> bool:
	var held: int = moon.store.get_count()
	return held >= FULL or (moon.age >= _LONGEST and held >= _LEAST)


func _fly(moon: Moon, delta: float) -> void:
	moon.age += delta
	var goal: Vector3 = moon.target.get_position() + Vector3.UP * 1.2
	moon.place = moon.place.move_toward(goal, _SPEED * delta)
	if moon.place.distance_to(goal) > 0.4 and moon.age < 3.0:
		return
	_go_off(moon, moon.place)


func _go_off(moon: Moon, at: Vector3) -> void:
	var bodies: int = moon.store.get_count()
	var place: Vector3 = RiftSpots.on_floor(_horde, at)
	moon.store.let_out(place)
	_blast(place, _BLAST, 1.0 + bodies * _BODY_SHARE)
	_rest(moon)


func _blast(place: Vector3, radius: float, strength: float) -> void:
	# The heap stands where it was put before the hit lands on it.
	CrushLater.book(self, place, radius, PortalShots.copy_hit(hit, strength))


func _rest(moon: Moon) -> void:
	moon.phase = Phase.CIRCLING
	moon.age = 0.0
	moon.rest = _REST
	moon.target = null


func _try_eclipse() -> void:
	for moon in _moons:
		if moon.phase != Phase.CIRCLING or not _is_ready(moon):
			return
	_center = RiftSpots.find_group(_horde, player.global_position, 0.0, 18.0)
	if not _center.is_finite():
		return
	for moon in _moons:
		moon.phase = Phase.MEETING


func _meet(moon: Moon, delta: float) -> void:
	var goal: Vector3 = _center + Vector3.UP * _ECLIPSE_HEIGHT
	moon.place = moon.place.move_toward(goal, _SPEED * 1.2 * delta)
	for other in _moons:
		if other.phase != Phase.MEETING or other.place.distance_to(goal) > 0.3:
			return
	_eclipse_left = _ECLIPSE_TIME
	_eclipse_wait = _ECLIPSE_WAIT
	_swallowed = 0
	for other in _moons:
		other.phase = Phase.OPEN
	_floor = VoidLook.make_floor(0.5, 1.8)
	_floor.scale = Vector3(_ECLIPSE_REACH, 1.0, _ECLIPSE_REACH) * 0.75
	add_child(_floor)
	_floor.global_position = _center + Vector3.UP * 0.1
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"well")


func _run_eclipse(delta: float) -> void:
	_eclipse_left -= delta
	_horde.pull_circle(_center, _ECLIPSE_REACH, _ECLIPSE_PULL)
	for index in _horde.query_circle(_center, _ECLIPSE_MOUTH):
		if _swallowed >= _ECLIPSE_ROOM:
			break
		var from: Vector3 = _horde.agents.positions[index]
		if _moons[_swallowed % 2].store.take(index):
			_swallowed += 1
			VoidFx.mark(self, from)
	if _eclipse_left > 0.0:
		return
	_floor.queue_free()
	var bodies: int = count_held()
	for moon in _moons:
		moon.store.let_out(_center)
		_rest(moon)
	_blast(_center, _ECLIPSE_MOUTH + 2.4, _ECLIPSE_HARM + bodies * _BODY_SHARE)
	GameEvents.camera_shake_requested.emit(0.6)
