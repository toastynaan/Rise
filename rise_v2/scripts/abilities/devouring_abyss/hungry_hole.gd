class_name HungryHole
extends Node3D
## The hole of the Devouring Abyss. It keeps about 6 m behind the way the
## player runs, and swings round them when they turn. It never comes closer
## than its rim and a step, so it is never under them or in front of them.
##
##   feed(souls)            it widens, each time a little less. Unfed it
##                          shrinks back in ten seconds
##   fill, radius           how full it is (0 to 1) and how wide
##   jump_to(place)         it is there now, and has to drift back
##   open_at(place, secs)   it stays there at full width (By the Fingertips)
##   stay(secs)             it stays there and shrinks
##   pinned                 a Foe that holds it under its feet (Anchor Chain)
##
## It never closes the way for anybody: normal enemies run across it. Where
## there is a wall it is shut, and opens again behind it. Made by AbyssRule.

const NARROW: float = 0.75
const WIDE: float = 2.5
const DISTANCE: float = 6.0
## A steady stream holds it half open. Only a burst of deaths at its rim, or
## one of the powers that fill it, opens it all the way.
const _FOOD: float = 0.14
const _SHRINK: float = 0.1
const _TURN: float = 2.4
const _GAP: float = 1.2
const _NEAR_PACE: float = 22.0
## Once it is far behind, it cannot keep up with a dash.
const _FAR: float = 7.5
const _FAR_PACE: float = 10.0
const _LEAD_PACE: float = 8.0
const _TOUCH_TICKS: int = 3
const _LOOK_TICKS: int = 4
const _OPEN_PACE: float = 5.0
const _TRIES: Array[float] = [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3]

var rule: AbyssRule
var player: PlayerController
var horde: HordeSim
var fill: float = 0.0
var radius: float = NARROW
var pinned: Foe
## Where it is led while it is held open. INF: it stays.
var led_to: Vector3 = Vector3.INF

var _held: float = 0.0
var _rest: float = 0.0
var _behind: Vector3 = Vector3.BACK
## Where it wants to be, as an offset from the player.
var _wanted: Vector3 = Vector3.BACK * DISTANCE
var _open: float = 0.0
var _before: Vector3
var _tick: int = 0
var _view: AbyssView


func begin() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_behind = -player.get_facing_direction()
	_look_for_room()
	global_position = RiftSpots.on_floor(horde, player.global_position + _wanted)
	_before = global_position
	_view = AbyssView.new()
	_view.top_level = true
	add_child(_view)


func feed(souls: int) -> void:
	for n in souls:
		fill += _FOOD * (1.0 - fill) * (1.0 - fill)
	_view.gulp()


func fill_up() -> void:
	fill = 1.0
	_view.gulp()


func is_over(place: Vector3) -> bool:
	return RiftSpots.flat_distance(place, global_position) <= radius + 0.4


func is_held() -> bool:
	return _held > 0.0 or _rest > 0.0


func jump_to(place: Vector3) -> void:
	global_position = RiftSpots.on_floor(horde, place)
	_before = global_position
	_open = 0.3


func open_at(place: Vector3, seconds: float) -> void:
	jump_to(place)
	fill_up()
	led_to = Vector3.INF
	_held = seconds
	_rest = 0.0


## It does not follow for a while, but shrinks as usual.
func stay(seconds: float) -> void:
	_rest = seconds


func _physics_process(delta: float) -> void:
	_tick += 1
	_rest -= delta
	_before = global_position
	if _held > 0.0:
		_held -= delta
		fill = 1.0
	else:
		fill = maxf(fill - _SHRINK * delta, 0.0)
	radius = move_toward(radius, lerpf(NARROW, WIDE, fill), 6.0 * delta)
	if _tick % _LOOK_TICKS == 0:
		_look_for_room()
	_move(delta)
	var is_shut: bool = not horde.nav.is_walkable_at(global_position)
	_open = move_toward(_open, 0.0 if is_shut else 1.0, _OPEN_PACE * delta)
	if _tick % _TOUCH_TICKS == 0 and _open > 0.6:
		rule.touch(global_position, radius)


func _move(delta: float) -> void:
	var next: Vector3 = global_position
	if _held > 0.0:
		if led_to.is_finite():
			next = global_position.move_toward(led_to, _LEAD_PACE * delta)
			if not horde.nav.is_walkable_at(next):
				return
	elif _rest > 0.0:
		return
	elif pinned != null and pinned.is_alive():
		next = global_position.move_toward(pinned.get_position(), _NEAR_PACE * delta)
	else:
		pinned = null
		next = _drift(delta)
	next.y = lerpf(global_position.y, horde.nav.height_at(next), 0.3)
	global_position = next


## Round the player, never across them.
func _drift(delta: float) -> Vector3:
	var center: Vector3 = player.global_position
	var offset: Vector3 = RiftSpots.flat(global_position - center)
	var distance: float = offset.length()
	if distance < 0.1:
		offset = _behind
	# From far off it comes straight, and swings round them when it is near.
	if distance > _FAR:
		return global_position.move_toward(Vector3(center.x, global_position.y, center.z), _FAR_PACE * delta)
	var angle: float = rotate_toward(atan2(offset.x, offset.z), atan2(_wanted.x, _wanted.z), _TURN * delta)
	var nearest: float = radius + _GAP
	var goal: float = maxf(move_toward(distance, _wanted.length(), _FAR_PACE * delta), nearest)
	var next: Vector3 = center + Vector3(sin(angle), 0.0, cos(angle)) * goal
	if distance < nearest:
		return next
	var flat: Vector3 = Vector3(next.x, global_position.y, next.z)
	return global_position.move_toward(flat, _NEAR_PACE * delta)


## Turns with the way the player runs, and finds floor in sight of them.
func _look_for_room() -> void:
	var pace: Vector3 = RiftSpots.flat(player.velocity)
	if pace.length_squared() > 1.0:
		_behind = -pace.normalized()
	var center: Vector3 = player.global_position
	var nearest: float = radius + _GAP
	for turn in _TRIES:
		var way: Vector3 = _behind.rotated(Vector3.UP, turn)
		for share: float in [1.0, 0.75, 0.55]:
			var offset: Vector3 = way * maxf(DISTANCE * share, nearest)
			if horde.is_reachable(center + offset) and horde.nav.has_clear_line(center, center + offset):
				_wanted = offset
				return
	_wanted = _behind * nearest


func _process(_delta: float) -> void:
	if _view == null:
		return
	_view.global_position = _before.lerp(global_position, Engine.get_physics_interpolation_fraction())
	_view.show_hole(radius, _open, fill)
