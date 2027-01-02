class_name WaterOrbShot
extends BoltShot
## One Water Orb in flight. It bursts on the first enemy it touches, or takes light ones
## along inside and bursts at the end of its way.
##
## Made in code by water_orb.gd: set the values of BoltShot and these, then call
## launch() and aim_at().

const _PULL_REACH: float = 2.6
const _PULL_PACE: float = 4.5
const _SWALLOW_REACH: float = 0.9
const _DROPS_A_METER: float = 2.0

var pulls: bool = false
## Great Orb: how many light enemies it takes along. 0 bursts on the first.
var swallows: int = 0
## Called with the place where it burst.
var on_burst: Callable

var _tail: BloodTail
var _inside: Array[int] = []
var _struck: Dictionary = {}
var _drops_due: float = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if is_queued_for_deletion():
		_tail.let_go()


func fly(delta: float) -> void:
	super(delta)
	if pulls:
		draw_in(_horde, global_position, _PULL_REACH * maxf(burst_radius / 1.5, 1.0), _PULL_PACE)
	if swallows > 0:
		_swallow()
	_drops_due += speed * delta * _DROPS_A_METER
	while _drops_due >= 1.0:
		_drops_due -= 1.0
		WaterFx.spray(self, global_position, get_velocity() * 0.3, 1.3)


## Light enemies near `place` slide toward it.
static func draw_in(horde: HordeSim, place: Vector3, reach: float, pace: float) -> void:
	for index in horde.query_circle(place, reach):
		var gap: Vector3 = (place - horde.agents.positions[index]).slide(Vector3.UP)
		if gap.length() > 0.5 and not horde.is_agent_heavy(index):
			WaterCurrent.push(horde, index, gap.normalized(), pace)


func _swallow() -> void:
	for index in _horde.query_circle(global_position, _SWALLOW_REACH + visual_radius):
		var serial: int = _horde.agents.serials[index]
		if _struck.has(serial):
			continue
		_struck[serial] = true
		if _inside.size() < swallows and not _horde.is_agent_heavy(index):
			_inside.append(serial)
	for n in _inside.size():
		var index: int = _horde.agents.find(_inside[n])
		if index != -1:
			var seat: Vector3 = WaterFx.around(_travelled * 0.8 + TAU * n / _inside.size()) * visual_radius * 0.8
			_horde.bodies.carry(index, global_position + seat + Vector3.DOWN * 0.5, speed * 2.5)


## A Great Orb flies on through light enemies. Heavy ones and bosses stop it.
func _has_reached_enemy() -> bool:
	if swallows <= 0:
		return super()
	for index in _horde.query_circle(global_position, _TOUCH_RADIUS):
		if _horde.is_agent_heavy(index):
			return true
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= enemy.radius + _TOUCH_RADIUS:
			return true
	return false


func _end() -> void:
	_burst()
	super()


func _burst() -> void:
	for serial in _inside:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.bodies.let_go(index)
	Hits.circle(self, global_position, burst_radius, _hit)
	var ground: Vector3 = Vector3(global_position.x, _horde.nav.height_at(global_position), global_position.z)
	WaterFx.crown(self, ground, burst_radius)
	WaterFx.hit(self, global_position, _direction, 1.6)
	Sfx.play(&"water_splash", -6.0)
	if on_burst.is_valid():
		on_burst.call(ground)


func _add_visual() -> void:
	add_child(WaterBall.make(visual_radius, 2))
	_tail = WaterRope.tail(visual_radius * 0.8, 1.9)
	add_child(_tail)
