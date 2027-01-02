class_name WaterWaveFront
extends Node3D
## One Water Wave on its way: a ridge of fat lobes that rolls along the ground,
## highest in the middle. It strikes each enemy once, carries the light ones along and
## throws them off where it breaks.
##
## Made in code by water_wave.gd: set the values, then call roll().

const _SPEED: float = 11.5
## How wide and tall it starts, as a share of its whole size.
const _STARTS_AT: float = 0.6
const _HEIGHT: float = 1.75
## Seconds between two rows of lobes, and how long each row lives.
const _ROW_GAP: float = 0.07
const _ROW_TIME: float = 0.46
const _LOBE_GAP: float = 0.45
## The sides hang back by this much of its half width.
const _BEND: float = 0.35
const _DEPTH: float = 0.75
const _MOST_CARRIED: int = 30
## Light enemies are thrown this way when it breaks, in m/s.
const _THROW_AHEAD: float = 6.0
const _THROW_UP: float = 3.6

var hit: HitInfo
var length: float = 8.0
var half_width: float = 1.2
var height: float = _HEIGHT
## Seconds that shallow water stays on its way. 0 for none.
var stays_wet: float = 0.0
## Called once with the place where it breaks and the way it went.
var on_end: Callable

var _way: Vector3 = Vector3.FORWARD
var _start: Vector3
var _travelled: float = 0.0
var _row_wait: float = 0.0
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim


func roll(source: Node, from: Vector3, way: Vector3) -> void:
	_way = way
	_horde = HordeSim.find(source)
	Level.of(source).add_child(self)
	global_position = from
	_start = from


func _physics_process(delta: float) -> void:
	if _horde == null:
		queue_free()
		return
	var from: Vector3 = global_position
	var next: Vector3 = from + _way * _SPEED * delta
	_travelled += _SPEED * delta
	if _travelled >= length or not _horde.nav.is_walkable_at(next):
		_break()
		return
	next.y = _horde.nav.height_at(next)
	global_position = next
	var side: Vector3 = _way.cross(Vector3.UP) * _get_half_width()
	_cuts.strip(self, next - side, next + side, _DEPTH, hit, _way)
	_carry()
	_row_wait -= delta
	if _row_wait <= 0.0:
		_row_wait += _ROW_GAP
		_raise_row(1.0, _ROW_TIME, _SPEED * 0.9)


func _get_half_width() -> float:
	return half_width * lerpf(_STARTS_AT, 1.0, smoothstep(0.0, 0.5, _travelled / length))


## Those it has struck stay in front of it.
func _carry() -> void:
	for index in _find_carried():
		WaterCurrent.push(_horde, index, _way, _SPEED)


## Light enemies right at the front that it has struck.
func _find_carried() -> Array[int]:
	var found: Array[int] = []
	var wide: float = _get_half_width()
	for index in _horde.query_circle(global_position, wide + _DEPTH):
		var offset: Vector3 = (_horde.agents.positions[index] - global_position).slide(Vector3.UP)
		if found.size() < _MOST_CARRIED and absf(offset.dot(_way)) < _DEPTH + 0.35 and not _horde.is_agent_heavy(index) and _cuts.was_cut(_horde.agents.serials[index]):
			found.append(index)
	return found


## Lobes across its front. They roll on with it, lean ahead and fall apart behind it.
func _raise_row(strength: float, seconds: float, pace: float) -> void:
	var lobes: WaterLobes = WaterLobes.of(self)
	var shed: WaterShed = WaterShed.of(self)
	var wide: float = _get_half_width()
	var side: Vector3 = _way.cross(Vector3.UP)
	var tall: float = height * strength * lerpf(_STARTS_AT, 1.0, smoothstep(0.0, 0.4, _travelled / length)) * clampf(0.75 + half_width * 0.15, 0.85, 1.35)
	var count: int = maxi(ceili(wide * 2.0 / _LOBE_GAP), 2)
	for n in count:
		var across: float = lerpf(-1.0, 1.0, (n + randf_range(0.1, 0.9)) / count)
		var foot: Vector3 = global_position + side * across * wide - _way * (across * across * _BEND * wide + randf_range(0.0, 0.5))
		if not _horde.nav.is_walkable_at(foot):
			continue
		foot.y = _horde.nav.height_at(foot)
		var own: float = tall * randf_range(0.6, 1.15) * (1.0 - 0.5 * across * across)
		lobes.add(foot, own * randf_range(0.9, 1.25), own, _way * randf_range(0.2, 0.45), seconds, 0.0, WaterFx.climb(self, foot, _way * pace))
		if n % 2 == 0:
			shed.jets.add(foot + Vector3.UP * own * 0.8, _way * _SPEED * randf_range(0.5, 1.1) + Vector3.UP * randf_range(1.5, 4.5) + side * across * 2.0, randf_range(0.035, 0.07), 0.0, foot.y + 0.04)
		shed.drops.add(foot + Vector3.UP * own * 0.8, _way * _SPEED * randf_range(0.4, 1.1) + Vector3.UP * randf_range(1.0, 5.0), randf_range(0.02, 0.05), 0.0, foot.y + 0.04)


## It breaks over whoever it carried.
func _break() -> void:
	set_physics_process(false)
	for index in _find_carried():
		_horde.bodies.throw(index, _way * _THROW_AHEAD + Vector3.UP * _THROW_UP, hit.damage * 0.25, hit.source)
	_raise_row(1.2, 0.5, 3.0)
	_raise_row(0.8, 0.55, 5.0)
	if stays_wet > 0.0:
		WaterCurrent.pour_lane(self, _start, global_position, half_width, stays_wet)
	if on_end.is_valid():
		on_end.call(global_position, _way)
	queue_free()
