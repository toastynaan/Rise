class_name LiveWire
extends Node3D
## The way a Bloodstream took, still live. Whoever stands in it is struck
## once a second. The blood under it does not dry while it lasts.
##
##   LiveWire.lay(self, way, hit, 4.0)

const _BEAT: float = 1.0
const _HALF_WIDTH: float = 1.1
const _STEP: float = 2.4

var _way: PackedVector3Array = PackedVector3Array()
var _hit: HitInfo
var _time_left: float
var _wait: float = 0.35


static func lay(source: Node, way: PackedVector3Array, hit: HitInfo, seconds: float) -> void:
	var wire: LiveWire = LiveWire.new()
	wire._way = _thin_out(way)
	wire._hit = hit
	wire._time_left = seconds
	Level.of(source).add_child(wire)


## Only every few meters a point.
static func _thin_out(way: PackedVector3Array) -> PackedVector3Array:
	var kept: PackedVector3Array = PackedVector3Array([way[0]])
	for n in range(1, way.size()):
		if way[n].distance_to(kept[-1]) >= _STEP or n == way.size() - 1:
			kept.append(way[n])
	if kept.size() == 1:
		kept.append(way[0] + Vector3.FORWARD * 0.5)
	return kept


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		queue_free()
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = _BEAT
		_strike()


func _strike() -> void:
	var struck: Dictionary = {}
	var lift: Vector3 = Vector3.UP * 0.2
	for n in _way.size() - 1:
		SpilledBlood.of(self).spill(_way[n], 0.8)
		LightningBolts.draw(self, _way[n] + lift, _way[n + 1] + lift, 0.45, 0.32, 0.8)
		LightningBolts.draw(self, _way[n] + lift, _way[n + 1] + lift, 0.14, _BEAT * 0.95, 0.0, BloodCurrent.TINT)
		for foe in LightningTargets.along(self, _way[n], _way[n + 1], _HALF_WIDTH, struck):
			foe.strike(_hit, Vector3.ZERO)
	LightningFx.flash(self, _way[_way.size() / 2], 7.0, 0.6)
	Sfx.play(&"bolt", -10.0)
