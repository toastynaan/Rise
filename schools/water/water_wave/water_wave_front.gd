class_name WaterWaveFront
extends Node3D
## One Water Wave on its way: a breaker that rolls along the ground, highest
## in the middle. It strikes each enemy once, carries the light ones along and
## throws them off where it breaks.
##
## Made in code by water_wave.gd: set the values, then call roll().

const _SPEED: float = 11.5
## How wide and tall it starts, as a share of its whole size.
const _STARTS_AT: float = 0.6
const _HEIGHT: float = 1.25
## However wide it is, it gets no taller than this share more.
const _TALLEST: float = 1.35
## Drops that fly off its crest for each meter it rolls.
const _DROPS: float = 6.0
## How fast it lies down on a slope.
const _TILTS: float = 9.0
const _RUNS_OUT: float = 0.42
## As many drops fly when it breaks as on so many meters of its way.
const _SPRAY: float = 4.0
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
var _drops_due: float = 0.0
var _breaker: WaterBreaker
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim


func roll(source: Node, from: Vector3, way: Vector3) -> void:
	_way = way
	_horde = HordeSim.find(source)
	Level.of(source).add_child(self)
	global_position = from
	_start = from
	global_basis = _get_lie()
	_breaker = WaterBreaker.front(_get_half_width(), height * clampf(0.75 + half_width * 0.15, 0.85, _TALLEST))
	add_child(_breaker)
	reset_physics_interpolation()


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
	global_basis = global_basis.slerp(_get_lie(), minf(_TILTS * delta, 1.0)).orthonormalized()
	_breaker.set_half_width(_get_half_width())
	var side: Vector3 = _way.cross(Vector3.UP) * _get_half_width()
	_cuts.strip(self, next - side, next + side, _DEPTH, hit, _way)
	_carry()
	_shed(_SPEED * delta)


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


## It looks along its way, and lies on the ground as the ground lies.
func _get_lie() -> Basis:
	return GroundTilt.get_basis(self, global_position) * Basis.looking_at(_way)


## Drops fly off its crest.
func _shed(run: float) -> void:
	var drops: ShedBatch = WaterShed.of(self).drops
	var side: Vector3 = _way.cross(Vector3.UP)
	_drops_due += run * _DROPS * _get_half_width()
	while _drops_due >= 1.0:
		_drops_due -= 1.0
		var across: float = randf_range(-0.9, 0.9)
		var place: Vector3 = global_position + side * across * _get_half_width() + Vector3.UP * height * (1.0 - 0.5 * across * across) + _way * 0.2
		drops.add(place, _way * _SPEED * randf_range(0.5, 1.15) + Vector3.UP * randf_range(0.5, 3.0) + side * across * 1.5, randf_range(0.018, 0.05), 0.0, global_position.y + 0.04)


## It breaks over whoever it carried.
func _break() -> void:
	set_physics_process(false)
	for index in _find_carried():
		_horde.bodies.throw(index, _way * _THROW_AHEAD + Vector3.UP * _THROW_UP, hit.damage * 0.25, hit.source)
	_breaker.let_go(_RUNS_OUT)
	_shed(_SPRAY)
	if stays_wet > 0.0:
		WaterCurrent.pour_lane(self, _start, global_position, half_width, stays_wet)
	if on_end.is_valid():
		on_end.call(global_position, _way)
	queue_free()
