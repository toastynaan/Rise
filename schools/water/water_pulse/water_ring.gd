class_name WaterRing
extends Node3D
## One ring of Water Pulse: a round wave that runs outward over shallow water and strikes
## each enemy once as it passes.
##
##   var ring: WaterRing = WaterRing.new()
##   ring.hit = make_hit(...)
##   ring.reach = 3.2
##   ring.release(self, place)

const _SPEED: float = 11.0
const _STARTS_AT: float = 0.5
const _HEIGHT: float = 0.62
const _HEIGHT_MOST: float = 0.95
const _BREAKS: float = 0.34
const _RUNS_OFF: float = 0.45
## Drops that fly off it for each meter it runs.
const _DROPS: float = 7.0

var hit: HitInfo
var reach: float = 3.2

var _radius: float = _STARTS_AT
var _drops_due: float = 0.0
var _breaker: WaterBreaker
var _pool: WaterPool
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim


func release(source: Node, place: Vector3) -> void:
	_horde = HordeSim.find(source)
	position = place
	Level.of(source).add_child(self)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_breaker = WaterBreaker.ring(minf(_HEIGHT * (0.7 + reach * 0.1), _HEIGHT_MOST))
	_breaker.set_radius(_radius)
	add_child(_breaker)
	_pool = WaterPool.circle(reach * 0.92)
	_pool.position.y = 0.07
	add_child(_pool)
	GroundTilt.lay(self)


func _process(delta: float) -> void:
	_radius = minf(_radius + _SPEED * delta, reach)
	_breaker.set_radius(_radius)


func _physics_process(delta: float) -> void:
	if _horde == null:
		queue_free()
		return
	_cuts.ring(self, global_position, 0.0, _radius + 0.3, hit)
	_shed(delta)
	if _radius >= reach:
		_breaker.let_go(_BREAKS)
		_pool.let_go(_RUNS_OFF)
		queue_free()


func _shed(delta: float) -> void:
	_drops_due += _SPEED * delta * _DROPS
	var drops: ShedBatch = WaterShed.of(self).drops
	while _drops_due >= 1.0:
		_drops_due -= 1.0
		var out: Vector3 = WaterFx.around(randf() * TAU)
		var place: Vector3 = global_position + out * _radius + Vector3.UP * 0.5
		drops.add(place, out * randf_range(3.0, 8.0) + Vector3.UP * randf_range(1.0, 3.5), randf_range(0.015, 0.045), 0.0, global_position.y + 0.04)
