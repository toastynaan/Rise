class_name ShardSwords
extends Node3D
## The swords made of the broken barrier. They circle the player in two rings,
## can be thrown and come back, and fly together when the barrier returns.
## Made by ShatterguardRule, which also makes their cut.
##
##   swords.arm(6)                  six leap out of the player
##   swords.throw(way, 15.0)        all of them fly, cut and come back
##   swords.lunge(foes)             each at another enemy, and back
##   swords.add(place)              one more joins from there
##   swords.gather()                they become the barrier again

enum Step { FLYING, RETURNING, CIRCLING, GATHERING }

const MOST: int = 24
const _INNER: float = 1.55
const _OUTER: float = 2.75
const _SPIN: float = 4.6
const _AGAIN: float = 0.5
const _HALF_WIDTH: float = 0.45
const _FLIGHT_WIDTH: float = 0.7
const _SPEED: float = 30.0
const _BACK_SPEED: float = 27.0
const _FAN: float = 0.6
const _SIZE: float = 1.6
const _LENGTH: float = 1.8
const _HEIGHT: float = 1.0


class Sword:
	var step: Step = Step.RETURNING
	var at: Vector3
	var way: Vector3 = Vector3.FORWARD
	var left: float = 0.0
	var target: Foe
	var cuts: CutOnce = CutOnce.new()


var rule: ShatterguardRule

var _swords: Array[Sword] = []
var _angle: float = 0.0
var _batch: MultiMesh
## True for swords with no broken barrier behind them. They go when back.
var _are_guests: bool = false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_batch = BarrierSteel.make_batch(self, MOST)


func count() -> int:
	return _swords.size()


func is_empty() -> bool:
	return _swords.is_empty()


func count_flying() -> int:
	return _swords.filter(func(sword: Sword) -> bool: return sword.step == Step.FLYING).size()


func get_places() -> PackedVector3Array:
	var places: PackedVector3Array = PackedVector3Array()
	for sword in _swords:
		places.append(sword.at)
	return places


func arm(count_wanted: int, are_guests: bool = false) -> void:
	_swords.clear()
	_are_guests = are_guests
	for n in mini(count_wanted, MOST):
		add(_center())


func add(place: Vector3) -> void:
	if _swords.size() >= MOST:
		return
	var sword: Sword = Sword.new()
	sword.at = Vector3(place.x, _center().y, place.z)
	_start_over(sword, Step.RETURNING)
	_swords.append(sword)


## A fan as wide as there are swords, all going the same way.
func throw(way: Vector3, reach: float) -> void:
	var side: Vector3 = way.cross(Vector3.UP)
	for n in _swords.size():
		var sword: Sword = _swords[n]
		var slot: float = n - (_swords.size() - 1) * 0.5
		sword.at = _center() + side * slot * _FAN + way * (0.6 - absf(slot) * 0.12)
		sword.way = way
		sword.left = reach
		sword.target = null
		_start_over(sword, Step.FLYING)
	Sfx.play(&"dash", -3.0)


## With fewer enemies than swords, the rest go to the first ones again.
func lunge(foes: Array[Foe]) -> void:
	if foes.is_empty():
		return
	for n in _swords.size():
		_swords[n].target = foes[n % foes.size()]
		_swords[n].left = 14.0
		_start_over(_swords[n], Step.FLYING)
	Sfx.play(&"dash", -3.0)


func gather() -> void:
	for sword in _swords:
		_start_over(sword, Step.GATHERING)


func _physics_process(delta: float) -> void:
	if _swords.is_empty():
		_batch.visible_instance_count = 0
		return
	_angle += _SPIN * delta
	var ring_cut: HitInfo = rule.make_cut(false)
	var flight_cut: HitInfo = rule.make_cut(true)
	var size: float = _get_size()
	for n in range(_swords.size() - 1, -1, -1):
		var sword: Sword = _swords[n]
		var from: Vector3 = sword.at
		match sword.step:
			Step.CIRCLING:
				_circle(sword, n, size, ring_cut)
			Step.FLYING:
				_fly(sword, delta)
				sword.cuts.strip(self, from, sword.at, _FLIGHT_WIDTH * size, flight_cut, RiftSpots.flat(sword.way).normalized())
			Step.RETURNING:
				if _go_to(sword, _get_place(n, size), delta):
					_start_over(sword, Step.CIRCLING)
				sword.cuts.strip(self, from, sword.at, _FLIGHT_WIDTH * size, flight_cut, RiftSpots.flat(sword.way).normalized())
			Step.GATHERING:
				if _go_to(sword, _center(), delta):
					_swords.remove_at(n)
	_after_step()


func _after_step() -> void:
	if _swords.is_empty():
		AegisFx.ring(self, rule.player.global_position, 1.6)
		Sfx.play(&"grasp", -10.0)
	elif _are_guests and _swords.all(func(sword: Sword) -> bool: return sword.step == Step.CIRCLING):
		gather()


func _circle(sword: Sword, n: int, size: float, hit: HitInfo) -> void:
	sword.at = _get_place(n, size)
	var out: Vector3 = _get_out(n)
	var along: Vector3 = Vector3.UP.cross(out)
	sword.way = (out + along * 0.55).normalized()
	var reach: Vector3 = sword.way * _LENGTH * 0.5 * size
	sword.cuts.strip(self, sword.at - reach, sword.at + reach, _HALF_WIDTH * size, hit, along)


func _fly(sword: Sword, delta: float) -> void:
	if sword.target != null and sword.target.is_alive():
		var gap: Vector3 = RiftSpots.flat(sword.target.get_position() - sword.at)
		if gap.length() < 0.7:
			sword.left = 0.0
		else:
			sword.way = gap.normalized()
	sword.at += sword.way * _SPEED * delta
	sword.left -= _SPEED * delta
	if sword.left <= 0.0 or not rule.horde.nav.is_walkable_at(sword.at):
		_start_over(sword, Step.RETURNING)


## True once it is there.
func _go_to(sword: Sword, goal: Vector3, delta: float) -> bool:
	var gap: Vector3 = goal - sword.at
	var step: float = _BACK_SPEED * delta
	if gap.length() <= step:
		sword.at = goal
		return true
	sword.way = gap.normalized()
	sword.at += sword.way * step
	return false


func _start_over(sword: Sword, step: Step) -> void:
	sword.step = step
	sword.cuts.forget()
	sword.cuts.again_after = _AGAIN if step == Step.CIRCLING else INF


func _get_out(n: int) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, _angle + TAU * n / _swords.size())


## Every other sword is in the outer ring, once there are enough for two.
func _get_place(n: int, size: float) -> Vector3:
	var radius: float = _OUTER if n % 2 == 1 and _swords.size() > 3 else _INNER
	return _center() + _get_out(n) * radius * size


func _get_size() -> float:
	return rule.player.stats.get_area_multiplier() * rule.player.offense.cut_length


func _center() -> Vector3:
	return rule.player.global_position + Vector3.UP * _HEIGHT


func _process(_delta: float) -> void:
	for n in _swords.size():
		_batch.set_instance_transform(n, StormSteel.aim(_swords[n].way, _swords[n].at, _SIZE))
	_batch.visible_instance_count = _swords.size()
