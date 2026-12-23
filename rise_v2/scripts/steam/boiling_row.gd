class_name BoilingRow
extends Node3D
## Boiling Fissure: a standing row of ice that shatters into scalding jets
## when fire touches it. The jets run along the row from there. Each one
## throws the light enemies on it up and leaves steam.
##
##   var row: BoilingRow = BoilingRow.new()
##   row.hit = make_hit(...)
##   row.time_left = 4.0        seconds the ice stands
##   row.wait(self, from, to)
##
## Fire is what ThermalShockRule.is_lit() says it is.

const _GAP: float = 1.3
const _BEAT: float = 0.1
const _RUN_TIME: float = 0.08
const _JET_RADIUS: float = 1.7
const _JET_LIFT: float = 1.9
const _CLOUD_RADIUS: float = 1.9
const _NOT_LIT: float = INF

var hit: HitInfo
var half_width: float = 1.2
var time_left: float = 4.0
## Jets that have gone off. For tests.
var jet_count: int = 0

var _places: Array[Vector3] = []
## Seconds until each piece boils. _NOT_LIT while no fire has come near.
var _fuses: PackedFloat32Array = PackedFloat32Array()
var _beat: float = 0.0


func wait(source: Node, from: Vector3, to: Vector3) -> void:
	var count: int = maxi(roundi(from.distance_to(to) / _GAP), 1)
	for n in count:
		_places.append(from.lerp(to, (n + 0.5) / count))
	_fuses.resize(count)
	_fuses.fill(_NOT_LIT)
	hit.throws = true
	hit.lift = _JET_LIFT
	hit.impact_damage = hit.damage * 0.4
	Level.of(source).add_child(self)


func _physics_process(delta: float) -> void:
	time_left -= delta
	_beat -= delta
	var rule: ThermalShockRule = ThermalShockRule.find(self)
	if _beat <= 0.0 and rule != null and time_left > 0.0:
		_beat = _BEAT
		for n in _places.size():
			if _fuses[n] == _NOT_LIT and rule.is_lit(_places[n], half_width):
				_fuses[n] = 0.0
	var is_running: bool = false
	for n in range(_places.size() - 1, -1, -1):
		if _fuses[n] == _NOT_LIT:
			continue
		is_running = true
		_fuses[n] -= delta
		if _fuses[n] <= 0.0:
			_boil(n)
	if _places.is_empty() or (time_left <= 0.0 and not is_running):
		queue_free()


## One piece goes off and sets off the pieces beside it.
func _boil(n: int) -> void:
	var place: Vector3 = _places[n]
	_places.remove_at(n)
	_fuses.remove_at(n)
	for other in _places.size():
		if _fuses[other] == _NOT_LIT and _places[other].distance_to(place) < _GAP * 1.6:
			_fuses[other] = _RUN_TIME
	jet_count += 1
	Hits.circle(self, place, _JET_RADIUS, hit)
	IceSpikes.clear(self, place, maxf(half_width, _GAP) + 0.2)
	IceShatter.throw(self, place + Vector3.UP * 0.8, 3, Vector3.UP * 5.0, 0.5)
	for k in 5:
		SteamPuffs.jet(self, place + Vector3.UP * (0.4 + k * 0.45), Vector3(randf_range(-1.2, 1.2), 7.0 + k * 1.6, randf_range(-1.2, 1.2)), 0.85, 0.35 + k * 0.05)
	SteamPuffs.burst(self, place, 1.4)
	SteamClouds.lay(self, place, _CLOUD_RADIUS)
	Sfx.play(&"blast", -13.0)
