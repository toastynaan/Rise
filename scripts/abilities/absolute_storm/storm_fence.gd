class_name StormFence
extends Node3D
## Storm Fence, what Glacier Breaker becomes with Absolute Storm. While a row
## of spikes stands, lightning runs along it once a second. It strikes those
## who squeeze between the spikes, and sets off the Frozen ones.
##
##   StormFence.raise(self, from, to, half_width, hit, 3.0)

const _BEAT: float = 1.0
const _FIRST: float = 0.35
const _POST_GAP: float = 1.7

var _from: Vector3
var _to: Vector3
var _half_width: float
var _hit: HitInfo
var _time_left: float
var _wait: float = _FIRST


static func raise(source: Node, from: Vector3, to: Vector3, half_width: float, hit: HitInfo, seconds: float) -> void:
	var fence: StormFence = StormFence.new()
	fence._from = from
	fence._to = to
	fence._half_width = half_width
	fence._hit = hit
	fence._time_left = seconds
	Level.of(source).add_child(fence)


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		queue_free()
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = _BEAT
		_run_along()


func _run_along() -> void:
	var ice: IceRules = IceRules.find(self)
	var way: Vector3 = (_to - _from).normalized()
	for foe in LightningTargets.along(self, _from, _to, _half_width, {}):
		var index: int = foe.get_index()
		if index != -1 and ice.is_frozen(index):
			AbsoluteStormRule.set_off(self, foe, _hit, way)
		else:
			foe.strike(_hit, way)
	_show()
	LightningFx.flash(self, (_from + _to) * 0.5, 7.0, 0.7)
	Sfx.play(&"bolt", -10.0)


## From spike to spike, and a thin thread that stays until the next time.
func _show() -> void:
	var side: Vector3 = (_to - _from).normalized().cross(Vector3.UP)
	var count: int = maxi(ceili(_from.distance_to(_to) / _POST_GAP), 1)
	var last: Vector3 = _from + Vector3.UP * 0.8
	for n in range(1, count + 1):
		var next: Vector3 = _from.lerp(_to, float(n) / count) + Vector3.UP * randf_range(0.7, 1.4) + side * _half_width * 0.5 * (1.0 if n % 2 == 0 else -1.0)
		LightningBolts.draw(self, last, next, 0.42, 0.3, 0.7)
		LightningBolts.draw(self, last, next, 0.1, _BEAT * 0.95, 0.0, AbsoluteStormRule.TINT)
		last = next
	LightningFx.sparks(self, last)
