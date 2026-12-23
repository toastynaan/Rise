class_name Curtain
extends Node3D
## The clap of Curtain Call. It lifts the bodies it was given on strings,
## sorts them into a left and a right half, and claps them together on a
## line. Every pair then carries its wounds together. Bleeding heavy enemies
## and bosses stay where they are, and the bodies nearest them are swung
## into them.
##
## Made in code by the skill: set the values below, then add it to the
## level.

const _LIFT_TIME: float = 0.5
const _CLAP_TIME: float = 0.2
const _PAUSE: float = 0.75
const _HEIGHT: float = 2.9
## How far the halves draw back before they are clapped, in meters.
const _DRAW_BACK: float = 1.3
const _MEET_HEIGHT: float = 0.9
const _CARRY_SPEED: float = 110.0
const _PER_TOUGH: int = 4
const _TOUGH_REACH: float = 9.0
const _MOST_BURSTS: int = 6
const _LINE_START: float = 2.0
const _STRING_TOP: float = 8.0
const _STRING_WIDTH: float = 0.03


## One body and what it is clapped against.
class Dancer:
	var serial: int
	var start: Vector3
	var meet: Vector3
	var back: Vector3
	var partner: Prey
	## False for the second of a pair, whose wounds the first has joined.
	var leads: bool = true


var origin: Vector3 = Vector3.ZERO
## The flat way the player aims.
var way: Vector3 = Vector3.FORWARD
var length: float = 24.0
var bodies: Array[int] = []
var toughs: Array[Prey] = []
## Dealt to both of each pair, and at once to those around them.
var hit: HitInfo
var splash: float = 1.6
## Claps still to come after the first.
var encores: int = 0
var clap_count: int = 0
var pair_count: int = 0

var _time: float = 0.0
var _horde: HordeSim
var _dancers: Array[Dancer] = []


func _ready() -> void:
	_horde = HordeSim.find(self)
	_line_up()


func _physics_process(delta: float) -> void:
	_time += delta
	if _time < 0.0:
		return
	if _dancers.is_empty():
		_line_up()
		if _dancers.is_empty():
			queue_free()
			return
	if _time >= _LIFT_TIME + _CLAP_TIME:
		_clap()
		return
	var strings: RedStrings = RedStrings.of(self)
	for dancer in _dancers:
		var index: int = _horde.agents.find(dancer.serial)
		if index == -1:
			continue
		var spot: Vector3 = dancer.start.lerp(dancer.back, smoothstep(0.0, 1.0, _time / _LIFT_TIME))
		if _time > _LIFT_TIME:
			spot = dancer.back.lerp(dancer.meet, pow((_time - _LIFT_TIME) / _CLAP_TIME, 2.0))
			# The hover height only follows slowly, and the clap is fast.
			_horde.agents.positions[index].y = maxf(spot.y, _horde.agents.positions[index].y - 0.25)
		_horde.bodies.carry(index, spot, _CARRY_SPEED)
		var place: Vector3 = _horde.get_agent_position(index)
		strings.draw(place.lerp(dancer.back, 0.5) + Vector3.UP * _STRING_TOP, place + Vector3.UP * 1.5, _STRING_WIDTH)


## Pairs up everything that is still alive.
func _line_up() -> void:
	_dancers.clear()
	var free: Array[int] = []
	for serial in bodies:
		var index: int = _horde.agents.find(serial)
		if index != -1 and not Puppet.is_puppet(serial):
			free.append(serial)
	_swing_into_toughs(free)
	var side: Vector3 = way.cross(Vector3.UP)
	free.sort_custom(func(a: int, b: int) -> bool: return (_get_place(a) - origin).dot(side) < (_get_place(b) - origin).dot(side))
	@warning_ignore("integer_division")
	var half: int = free.size() / 2
	var left: Array = free.slice(0, half)
	var right: Array = free.slice(half)
	for half_list: Array in [left, right]:
		half_list.sort_custom(func(a: int, b: int) -> bool: return (_get_place(a) - origin).dot(way) < (_get_place(b) - origin).dot(way))
	for n in right.size():
		if left.is_empty():
			break
		# With an odd number, the last one goes in with the last pair.
		var other: int = left[mini(n, left.size() - 1)]
		var along: float = ((_get_place(right[n]) + _get_place(other)) * 0.5 - origin).dot(way)
		var meet: Vector3 = _get_line_point(along)
		if n < left.size():
			_add(other, meet, right[n], -side, false)
		_add(right[n], meet, other, side, true)


func _swing_into_toughs(free: Array[int]) -> void:
	for tough in toughs:
		if not tough.is_alive():
			continue
		var place: Vector3 = tough.get_place()
		free.sort_custom(func(a: int, b: int) -> bool: return _get_place(a).distance_squared_to(place) < _get_place(b).distance_squared_to(place))
		for n in mini(_PER_TOUGH, free.size()):
			if _get_place(free[0]).distance_to(place) > _TOUGH_REACH:
				break
			var serial: int = free.pop_front()
			var away: Vector3 = (_get_place(serial) - place).slide(Vector3.UP).normalized()
			var dancer: Dancer = _add(serial, place + away * 0.6 * tough.get_size() + Vector3.UP * _MEET_HEIGHT, 0, away, true)
			dancer.partner = tough


func _add(serial: int, meet: Vector3, partner: int, outward: Vector3, leads: bool) -> Dancer:
	var dancer: Dancer = Dancer.new()
	dancer.serial = serial
	dancer.start = _get_place(serial)
	dancer.back = dancer.start + outward * _DRAW_BACK
	dancer.back.y = _horde.nav.height_at(dancer.start) + _HEIGHT
	dancer.meet = meet
	dancer.leads = leads
	if partner != 0:
		dancer.partner = Prey.of_index(_horde, _horde.agents.find(partner))
	_dancers.append(dancer)
	return dancer


## The point on the line this far out, before the first wall.
func _get_line_point(along: float) -> Vector3:
	along = clampf(along, _LINE_START, length)
	var clear: float = _LINE_START
	while clear < along and _horde.nav.is_walkable_at(origin + way * (clear + 0.6)):
		clear += 0.6
	var point: Vector3 = origin + way * minf(along, clear)
	point.y = _horde.nav.height_at(point) + _MEET_HEIGHT
	return point


func _clap() -> void:
	clap_count += 1
	var struck: Dictionary = {}
	for dancer in _dancers:
		if not dancer.leads:
			continue
		var index: int = _horde.agents.find(dancer.serial)
		if index != -1 and dancer.partner.is_alive():
			dancer.partner.join(index)
		_burst_at(dancer)
	for dancer in _dancers:
		var index: int = _horde.agents.find(dancer.serial)
		if index == -1:
			continue
		var inward: Vector3 = (dancer.meet - dancer.back).slide(Vector3.UP).normalized()
		_horde.bodies.let_go(index)
		struck[dancer.serial] = true
		_horde.damage_agent(index, hit, inward)
		if dancer.partner.is_tough() and not struck.has(dancer.partner.key):
			struck[dancer.partner.key] = true
			dancer.partner.strike(hit, inward)
	_splash(struck)
	GameEvents.camera_shake_requested.emit(0.45)
	Sfx.play(&"blast", -4.0)
	Sfx.play(&"impact", 0.0)
	_dancers.clear()
	if encores <= 0:
		queue_free()
		return
	encores -= 1
	_time = -_PAUSE


func _burst_at(dancer: Dancer) -> void:
	pair_count += 1
	var feet: Vector3 = dancer.meet + Vector3.DOWN * _MEET_HEIGHT
	SpilledBlood.of(self).spill(feet, 1.0)
	if pair_count % 40 <= _MOST_BURSTS:
		BloodFx.burst(self, feet, 2.0)
	else:
		BloodFx.spray(self, dancer.meet, Vector3.UP, 1.2)


## Hurts what stood where the bodies met.
func _splash(struck: Dictionary) -> void:
	for dancer in _dancers:
		if not dancer.leads:
			continue
		for index in _horde.query_circle(dancer.meet, splash):
			var serial: int = _horde.agents.serials[index]
			if struck.has(serial):
				continue
			struck[serial] = true
			var away: Vector3 = (_horde.get_agent_position(index) - dancer.meet).slide(Vector3.UP).normalized()
			_horde.damage_agent(index, hit, away)


func _get_place(serial: int) -> Vector3:
	return _horde.get_agent_position(_horde.agents.find(serial))
