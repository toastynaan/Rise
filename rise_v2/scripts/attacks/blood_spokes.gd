class_name BloodSpokes
extends Node3D
## Hellfire Fireball: lines of blood that race outward over the floor from a
## burst, like the spokes of a wheel. Each wets the floor on its way and
## wounds the enemies it splashes, once.
##
## Made in code by the Fireball ability: set the values, add it to the
## level, then call splash(). It frees itself.

const _TIME: float = 0.26
const _WIDTH: float = 0.7
const _MOST_WOUNDED: int = 30

var count: int = 6
var inner: float = 0.8
var length: float = 5.0
## Decides how bad the wounds are.
var wound_damage: float = 8.0

var _age: float = 0.0
var _reached: float = 0.0
var _turn: float = 0.0
var _wounded: Dictionary = {}
var _horde: HordeSim
var _blood: SpilledBlood


func splash(place: Vector3) -> void:
	_horde = HordeSim.find(self)
	_blood = SpilledBlood.of(self)
	global_position = place
	_turn = randf() * TAU
	_reached = inner
	BloodFx.burst(self, place, inner + 1.0)
	for n in count:
		var way: Vector3 = _way_of(n)
		BloodFx.spray(self, place + Vector3.UP * 0.4 + way * inner, way + Vector3.UP * 0.25, 1.0)


func _physics_process(delta: float) -> void:
	_age += delta
	var share: float = clampf(_age / _TIME, 0.0, 1.0)
	# Fast at first, then it runs dry.
	var now: float = lerpf(inner, length, 1.0 - (1.0 - share) * (1.0 - share))
	for n in count:
		_wet(_way_of(n), _reached, now)
	_reached = now
	if share >= 1.0:
		queue_free()


func _wet(way: Vector3, from: float, to: float) -> void:
	var start: Vector3 = global_position + way * from
	var end: Vector3 = global_position + way * to
	if not _horde.nav.is_walkable_at(end):
		return
	var steps: int = maxi(ceili((to - from) / (SpilledBlood.CELL * 0.6)), 1)
	for n in steps:
		_blood.spill(start.lerp(end, float(n + 1) / steps), 0.0)
	BloodFx.tendril(self, global_position + way * maxf(to - 1.6, 0.0) + Vector3.UP * 0.1, end + Vector3.UP * 0.12, 0.17)
	for index in _horde.query_circle((start + end) * 0.5, (to - from) * 0.5 + _WIDTH):
		var serial: int = _horde.agents.serials[index]
		if _wounded.size() < _MOST_WOUNDED and not _wounded.has(serial):
			_wounded[serial] = true
			_horde.wounds.open(index, 1, wound_damage)
	for enemy in Hits.get_big_enemies(self):
		var key: int = -enemy.get_instance_id()
		if not _wounded.has(key) and Hits.distance_to_line(enemy.global_position, start, end) < enemy.radius + _WIDTH:
			_wounded[key] = true
			_horde.wounds.open_boss(enemy, 1, wound_damage)


func _way_of(n: int) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, _turn + TAU * n / count)
