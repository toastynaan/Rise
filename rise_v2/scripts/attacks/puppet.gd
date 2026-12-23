class_name Puppet
extends Node3D
## One seized enemy that fights for the player (Bloodgrip). It hangs on red
## strings from above, walks at the nearest of its own kind and beats them.
## The crowd has to go around it. When the time is up the strings are cut:
## it drops, wounded.
##
## Made in code: set the values below, then add it to the level. It frees
## itself, also when the puppet dies.

const _SIGHT: float = 10.0
const _LOOK_TICKS: int = 8
const _PACE: float = 6.5
const _BLOW_EVERY: float = 0.65
const _STAND_OFF: float = 1.5
const _HOVER: float = 0.14
const _STRIDE: float = 1.6
const _MOST_HITS: int = 14
const _RELEASE_WOUNDS: int = 3
const _STRING_TOP: float = 7.0
const _STRING_WIDTH: float = 0.035

## The serials of every enemy that is a puppet now.
static var _taken: Dictionary = {}

var serial: int = 0
var time_left: float = 5.0
var reach: float = 2.0
## Built by the owner. One blow, dealt to everything in front of it.
var hit: HitInfo
var blow_count: int = 0

var _horde: HordeSim
var _blocker: HordeBlockers.Blocker = HordeBlockers.Blocker.new()
var _foe: Prey
var _tick: int = 0
var _blow_wait: float = 0.35
## 1 just after a blow, then back to 0.
var _swing: float = 0.0
var _size: float = 1.5


static func is_puppet(enemy_serial: int) -> bool:
	return _taken.has(enemy_serial)


## The toughest heavy enemy in reach that is free, as a serial. -1 if there
## is none. With `takes_light` it falls back on the toughest light one.
static func find_body(horde: HordeSim, place: Vector3, max_range: float, takes_light: bool) -> int:
	var best: int = -1
	var best_score: float = 0.0
	for index in horde.query_circle(place, max_range):
		var is_heavy: bool = horde.is_agent_heavy(index)
		if not is_heavy and not takes_light:
			continue
		if _taken.has(horde.agents.serials[index]) or horde.agents.throw_marks[index] != 0 or horde.bodies.has(index, HordeBodies.Flag.STANDING):
			continue
		var score: float = horde.get_agent_health(index) + 100000.0 * float(is_heavy)
		if score > best_score:
			best_score = score
			best = horde.agents.serials[index]
	return best


func _ready() -> void:
	_horde = HordeSim.find(self)
	_taken[serial] = true
	var prey: Prey = Prey.of_index(_horde, _horde.agents.find(serial))
	_size = prey.get_size()
	reach *= _size / 1.5
	hit.throws = true
	hit.lift = 0.5
	hit.wounds = maxi(hit.wounds, 1)
	_blocker.radius = 0.5 * _size
	_blocker.position = prey.get_place()
	_horde.blockers.list.append(_blocker)
	BloodFx.ring(self, prey.get_place(), 1.6)
	Sfx.play(&"grasp", -2.0)


func _exit_tree() -> void:
	_taken.erase(serial)
	if is_instance_valid(_horde):
		_horde.blockers.list.erase(_blocker)


func _physics_process(delta: float) -> void:
	time_left -= delta
	var index: int = _horde.agents.find(serial)
	if index == -1:
		queue_free()
		return
	if time_left <= 0.0:
		_let_go(index)
		return
	_tick += 1
	if _foe == null or not _foe.is_alive() or _tick % _LOOK_TICKS == 0:
		_foe = _find_foe(_horde.get_agent_position(index))
	_walk(index, delta)
	_blow_wait -= delta
	_swing = move_toward(_swing, 0.0, delta * 4.0)
	if _blow_wait <= 0.0 and _foe != null and _is_near(_horde.get_agent_position(index)):
		_blow_wait = _BLOW_EVERY
		_blow(index)
	_draw_strings(_horde.agents.find(serial))


## Walks at its foe, jerking from step to step.
func _walk(index: int, delta: float) -> void:
	var agents: HordeAgents = _horde.agents
	var place: Vector3 = agents.positions[index]
	var goal: Vector3 = place
	if _foe != null:
		var gap: Vector3 = (_foe.get_place() - place).slide(Vector3.UP)
		goal += gap.normalized() * maxf(gap.length() - _STAND_OFF, 0.0)
		agents.yaws[index] = lerp_angle(agents.yaws[index], atan2(-gap.x, -gap.z), minf(delta * 12.0, 1.0))
	var jerk: float = absf(sin(time_left * 7.0))
	goal.y = _horde.nav.height_at(place) + _HOVER + 0.22 * jerk * float(goal != place)
	_horde.bodies.carry(index, goal, _PACE * (0.5 + jerk))
	agents.walk_phases[index] += Vector2(agents.knock_x[index], agents.knock_z[index]).length() * delta * _STRIDE
	# It is held upright, and thrown forward with every blow.
	agents.spins[index] = 0.0
	agents.tilts[index] = sin(time_left * 5.0) * 0.08 - _swing * 0.65
	_blocker.position = place


func _is_near(place: Vector3) -> bool:
	return place.distance_to(_foe.get_place()) < _STAND_OFF + reach * 0.5


func _find_foe(place: Vector3) -> Prey:
	var skip: Dictionary = _taken
	return Prey.nearest(self, place, _SIGHT, skip)


func _blow(index: int) -> void:
	blow_count += 1
	_swing = 1.0
	var place: Vector3 = _horde.get_agent_position(index)
	var way: Vector3 = (_foe.get_place() - place).slide(Vector3.UP).normalized()
	var middle: Vector3 = place + way * reach * 0.6
	var hits: int = 0
	for other in _horde.query_circle(middle, reach):
		if _taken.has(_horde.agents.serials[other]) or hits >= _MOST_HITS:
			continue
		hits += 1
		var away: Vector3 = (_horde.get_agent_position(other) - place).slide(Vector3.UP).normalized()
		_horde.damage_agent(other, hit, (away + way).normalized())
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(middle) <= reach + enemy.radius:
			enemy.take_hit(hit, way)
	DustClouds.puff(self, middle, 0.9)
	Sfx.play(&"impact", -5.0)


func _draw_strings(index: int) -> void:
	if index == -1:
		return
	var place: Vector3 = _horde.get_agent_position(index)
	var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, _horde.agents.yaws[index])
	var strings: RedStrings = RedStrings.of(self)
	var pull: float = 0.35 * _swing
	for corner: Vector2 in [Vector2(-0.42, 1.0), Vector2(0.42, 1.0), Vector2(-0.16, 1.62), Vector2(0.16, 1.62)]:
		var low: Vector3 = place + (side * corner.x + Vector3.UP * (corner.y - pull)) * _size
		strings.draw(place + side * corner.x * 2.6 + Vector3.UP * _STRING_TOP, low, _STRING_WIDTH)


## The strings are cut.
func _let_go(index: int) -> void:
	var place: Vector3 = _horde.get_agent_position(index)
	_horde.bodies.let_go(index)
	_horde.wounds.open(index, _RELEASE_WOUNDS, hit.damage)
	_horde.agents.tilts[index] = 0.0
	SpilledBlood.of(self).spill(place, 1.0)
	BloodFx.burst(self, place, 1.8)
	queue_free()
