class_name FlyingDragon
extends Node3D
## A dragon of fire in flight. It burns everyone along its way, each once.
##
## With `leaps` it hunts: from one Burning enemy to the next, that many at
## most. Without, it flies straight along `way` for `distance` meters.
##
##   var dragon: FlyingDragon = FlyingDragon.new()
##   dragon.hit = make_hit(...)
##   dragon.leaps = 8
##   Level.of(self).add_child(dragon)
##   dragon.launch(place, way)

const _SPEED: float = 20.0
## Over the heads, where it can be seen.
const _HEIGHT: float = 2.05
const _POINTS: int = 26
const _SPACING: float = 0.24
const _TURN: float = 11.0
const _FADE: float = 0.35
## It would rather fly to one at least this far away.
const _LEAST_LEAP: float = 3.0
## It gives up on an enemy it cannot catch after so long.
const _LONGEST_LEAP: float = 1.6

var hit: HitInfo
var leaps: int = 0
## How far the next Burning enemy may be.
var reach: float = 14.0
var distance: float = 14.0
var half_width: float = 1.3
var size: float = 1.3

var _way: Vector3
var _target: Foe
var _met: Dictionary = {}
var _flown: float = 0.0
var _leap_time: float = 0.0
var _fade_left: float = _FADE
var _is_done: bool = false
var _time: float = 0.0
var _cuts: CutOnce = CutOnce.new()
var _trail: PackedVector3Array = PackedVector3Array()
var _body: DragonBody
var _head: Vector3


func launch(place: Vector3, way: Vector3) -> void:
	_way = way
	_head = place + Vector3.UP * _HEIGHT
	global_position = place
	_cuts.again_after = 1.2
	_body = DragonBody.new()
	_body.size = size
	add_child(_body)
	_trail.append(_head)
	if leaps > 0:
		_find_next()


func _physics_process(delta: float) -> void:
	_time += delta
	if _is_done:
		_fade_left -= delta
		_head += (_way + Vector3.UP * 0.8) * _SPEED * 0.6 * delta
		if _fade_left <= 0.0:
			queue_free()
		return
	if _target != null:
		_chase(delta)
	var from: Vector3 = _head
	_head += _way * _SPEED * delta
	_head.y = lerpf(_head.y, HordeSim.find(self).nav.height_at(_head) + _HEIGHT, minf(delta * 8.0, 1.0))
	_flown += _SPEED * delta
	_cuts.strip(self, from, _head, half_width, hit, _way)
	if _target == null and _flown >= distance:
		_is_done = true


func _chase(delta: float) -> void:
	_leap_time += delta
	var gap: Vector3 = RiftSpots.flat(_target.get_position() - _head)
	if gap.length() < 0.9 or _leap_time > _LONGEST_LEAP or not _target.is_alive():
		_find_next()
		if _target == null:
			return
		gap = RiftSpots.flat(_target.get_position() - _head)
	# It turns harder the longer it takes, so it never circles its prey.
	var turn: float = _way.signed_angle_to(gap.normalized(), Vector3.UP)
	var most: float = (_TURN + _leap_time * 20.0) * delta
	_way = _way.rotated(Vector3.UP, clampf(turn, -most, most)).normalized()


## With nobody left who burns it flies on a little and goes out.
func _find_next() -> void:
	_target = null
	_leap_time = 0.0
	if leaps > 0:
		_target = find_burning(self, _head, reach, _met, _LEAST_LEAP)
		if _target == null:
			_target = find_burning(self, _head, reach, _met)
	if _target != null:
		leaps -= 1
		_met[_target.get_key()] = true
	else:
		distance = _flown + 3.0


## The nearest Burning enemy or boss that is `beyond` meters away or more, or
## null.
static func find_burning(source: Node, place: Vector3, within: float, skip: Dictionary, beyond: float = 0.0) -> Foe:
	var horde: HordeSim = HordeSim.find(source)
	var best: Foe = null
	var nearest: float = within
	for index in horde.status.burn.find_near(place, within):
		var gap: float = RiftSpots.flat_distance(horde.agents.positions[index], place)
		if gap < nearest and gap >= beyond and not skip.has(horde.agents.serials[index]):
			nearest = gap
			best = Foe.from_swarm(horde, index)
	for enemy in BurnRules.get_burning_bosses(source):
		var gap: float = enemy.get_flat_distance_to(place)
		if gap < nearest and gap >= beyond and not skip.has(-enemy.get_instance_id()):
			nearest = gap
			best = Foe.from_boss(enemy)
	return best


func _process(_delta: float) -> void:
	if _trail.is_empty():
		return
	# It winds from side to side and up and down as it flies.
	var side: Vector3 = _way.cross(Vector3.UP)
	var place: Vector3 = _head + side * sin(_time * 11.0) * 0.28 + Vector3.UP * cos(_time * 8.0) * 0.2
	if place.distance_to(_trail[0]) > _SPACING:
		var steps: int = mini(int(place.distance_to(_trail[0]) / _SPACING), _POINTS)
		var start: Vector3 = _trail[0]
		for n in steps:
			_trail.insert(0, start.lerp(place, float(n + 1) / steps))
		_trail.resize(mini(_trail.size(), _POINTS))
	_body.show_along(_trail, clampf(_fade_left / _FADE, 0.0, 1.0))
