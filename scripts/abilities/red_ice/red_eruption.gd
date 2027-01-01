class_name RedEruption
extends Node3D
## Spilled blood that erupts as red ice, in a wave that runs outward. It
## throws light enemies straight up, and they come down on the spikes it
## leaves. Crimson Glacier and Red Winter use it.
##
##   var eruption: RedEruption = RedEruption.new()
##   eruption.hit = make_hit(...)
##   eruption.release(self, center, 11.0, 45)

const _SPEED: float = 20.0
const _REACH: float = 0.95
const _LIFT: float = 1.0
const _SHAKE_EVERY: int = 6
const _WALL_FORCE: float = 12.0

var hit: HitInfo

var _center: Vector3
var _places: Array[Vector3] = []
var _age: float = 0.0
var _done: int = 0
var _touched: Dictionary = {}
var _horde: HordeSim


func release(source: Node, center: Vector3, reach: float, most: int) -> void:
	_center = center
	_horde = HordeSim.find(source)
	hit.lift = _LIFT
	hit.throws = true
	hit.impact_damage = hit.damage * 0.4
	var blood: SpilledBlood = SpilledBlood.of(source)
	var wet: Array[Vector3] = []
	wet.assign(Array(blood.get_places(center, reach)))
	# Of a lake only every so many cells erupt, but all of it is used up.
	wet.shuffle()
	_places = wet.slice(0, most)
	for place in wet:
		blood.drink(place, 0.1, 1)
	_places.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return a.distance_squared_to(center) < b.distance_squared_to(center))
	Level.of(source).add_child(self)
	Sfx.play(&"spell", -2.0)


func _physics_process(delta: float) -> void:
	_age += delta
	while _done < _places.size() and _places[_done].distance_to(_center) <= _age * _SPEED:
		_erupt(_places[_done])
		_done += 1
	if _done >= _places.size():
		queue_free()


func _erupt(place: Vector3) -> void:
	var spikes: RedSpikes = RedSpikes.of(self)
	if spikes != null:
		spikes.grow(place, 1.0)
	for index in _horde.query_circle(place, _REACH):
		_strike(Foe.from_swarm(_horde, index))
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(place) <= _REACH + enemy.radius:
			_strike(Foe.from_boss(enemy))
	if _done % 3 == 0:
		BloodFx.ring(self, place, 1.3)
		FrostFx.chips(self, place + Vector3.UP * 0.5)
	if _done % _SHAKE_EVERY == 0:
		GameEvents.camera_shake_requested.emit(0.12)
		Destruction.blast(get_tree(), place, 1.5, _WALL_FORCE)
		Sfx.play(&"impact", -7.0)


func _strike(foe: Foe) -> void:
	if _touched.has(foe.get_key()):
		return
	_touched[foe.get_key()] = true
	# No sideways push: they come down where they stood.
	foe.strike(hit, Vector3.ZERO)
