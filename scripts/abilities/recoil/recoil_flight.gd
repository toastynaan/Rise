class_name RecoilFlight
extends Node
## Fires the player like a shot: a low arc that throws light enemies aside and
## ends in a crater. A heavy enemy or boss in the way stops it at once and takes
## the crater. The player is not safe on the way.
##
## Child of RecoilRule. It moves the player through SkillSlots.movers.
##
##   flight.fire(way, 15.0, 5)     the way, how far, and the dents behind it. A
##                                 zero way is straight up, and down harder
##   flight.fire(way, 15.0, 5, 3)  the last number makes the crater wider
##   flight.shots, flight.landings counters, for abilities that wait for one
##   flight.way, last_reach, get_speed(), last_place

const _MIN_TIME: float = 0.36
const _TIME_PER_METER: float = 0.02
const _GRAVITY: float = 28.0
const _RISE: float = 1.8
const _RISE_PER_DENT: float = 0.45
const _DIVE: float = 36.0
const _LONGEST: float = 2.0
const _HALF_WIDTH: float = 1.35
const _MOST_THROWN: int = 40
const _MOST_CARRIED: int = 8
const _ASIDE_FORCE: float = 10.0
const _MOW_WORTH: float = 0.7
const _CRATER_RADIUS: float = 2.3
const _RADIUS_PER_DENT: float = 0.3
const _RADIUS_PER_EXTRA: float = 0.45
const _CRATER_WORTH: float = 0.9
const _WORTH_PER_DENT: float = 0.28
const _HARDER: float = 1.35
const _WHO: StringName = &"recoil_flight"

var player: PlayerController
var aegis: AegisRules
var way: Vector3 = Vector3.ZERO
var last_reach: float = 6.0
var last_dents: int = 2
var last_place: Vector3
var last_radius: float = 0.0
var shots: int = 0
var landings: int = 0

var _is_flying: bool = false
var _is_dropping: bool = false
var _age: float = 0.0
var _time: float = 0.4
var _extra: int = 0
var _from: Vector3
var _struck: Dictionary = {}
var _thrown: int = 0
var _carried: Array[int] = []
var _horde: HordeSim


func _ready() -> void:
	_horde = HordeSim.find(self)
	player.skills.movers.append(self)


func _exit_tree() -> void:
	player.skills.movers.erase(self)
	_finish()


func is_flying() -> bool:
	return _is_flying


func get_speed() -> float:
	return last_reach / _time


func fire(new_way: Vector3, reach: float, dents: int, extra: int = 0) -> void:
	way = new_way
	last_reach = reach
	last_dents = dents
	_extra = extra
	_time = _MIN_TIME + _TIME_PER_METER * reach
	_age = 0.0
	_is_flying = true
	_is_dropping = false
	_struck.clear()
	_thrown = 0
	_from = player.global_position
	shots += 1
	(player.get_node("CrowdPush") as PlayerCrowdPush).ignored_by[_WHO] = true
	ForceFx.burst(self, _from, 1.8)
	AegisFx.ring(self, _from, 2.4)
	AegisFx.pieces(self, _from + Vector3.UP, 5, -way)
	GameEvents.camera_shake_requested.emit(0.15 + 0.05 * dents)
	Sfx.play(&"blast", -6.0)


## Damage that the player's bonuses still raise. A blow of the Force school.
func make_hit(damage: float, force: float) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, damage, force, Schools.School.FORCE)
	hit.source = RecoilRule.SOURCE
	return hit


## Asked by SkillSlots, as one of its movers.
func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if not _is_flying:
		return velocity
	_age += delta
	if _is_dropping:
		return Vector3(0.0, -_DIVE, 0.0)
	if way == Vector3.ZERO:
		var speed: float = sqrt(2.0 * _GRAVITY * (_RISE + _RISE_PER_DENT * last_dents)) - _GRAVITY * _age
		return Vector3(velocity.x * 0.3, speed if speed > 0.0 else -_DIVE, velocity.z * 0.3)
	(player.get_node("VisualRoot") as PlayerFacing).turn_toward(way, delta)
	var level: Vector3 = way * get_speed()
	return Vector3(level.x, _GRAVITY * (_time * 0.5 - _age), level.z)


func after_move(_on_floor: bool) -> void:
	pass


func blocks_jump() -> bool:
	return false


func ignores_crowd() -> bool:
	return false


func _physics_process(_delta: float) -> void:
	if not _is_flying:
		return
	var place: Vector3 = player.global_position
	if way != Vector3.ZERO and not _is_dropping:
		_mow(_from, place)
		var wanted: float = get_speed() / Engine.physics_ticks_per_second
		if _age > 0.06 and RiftSpots.flat_distance(_from, place) < wanted * 0.35:
			_is_dropping = true
		if player.traits.has(&"battering_body"):
			_ram(place)
	_from = place
	if _age > 0.1 and player.is_on_floor() or _age > _LONGEST:
		_land(place)


func _mow(from: Vector3, to: Vector3) -> void:
	var hit: HitInfo = make_hit(aegis.get_answer_damage() * _MOW_WORTH, _ASIDE_FORCE)
	hit.is_secondary = true
	hit.lift = 0.5
	for foe in LightningTargets.along(self, from, to, _HALF_WIDTH, _struck):
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - from)
		var index: int = foe.get_index()
		if index == -1 or _horde.is_agent_heavy(index):
			if offset.dot(way) > 0.0:
				_is_dropping = true
			continue
		_thrown += 1
		hit.throws = _thrown <= _MOST_THROWN
		var side: Vector3 = way.cross(Vector3.UP)
		side *= 1.0 if offset.dot(side) >= 0.0 else -1.0
		foe.strike(hit, (way * 0.6 + side).normalized())


## Battering Body: walls that can break do, and the nearest come along.
func _ram(place: Vector3) -> void:
	var front: Vector3 = place + way * 1.1
	Destruction.blast(get_tree(), front, 1.6, 30.0)
	if _carried.size() < _MOST_CARRIED:
		for serial in _horde.bodies.force.pick_light(front + way, 1.4, _MOST_CARRIED - _carried.size()):
			if serial not in _carried:
				_carried.append(serial)
				_struck[serial] = true
	for n in _carried.size():
		var index: int = _horde.agents.find(_carried[n])
		if index == -1:
			continue
		var side: float = (n % 4 - 1.5) * 0.55
		@warning_ignore("integer_division")
		var slot: Vector3 = front + way.cross(Vector3.UP) * side + Vector3.UP * (0.1 + 0.6 * (n / 4))
		_horde.bodies.carry(index, slot, get_speed() * 2.0)


func _land(place: Vector3) -> void:
	var harder: float = _HARDER if way == Vector3.ZERO else 1.0
	last_place = place
	last_radius = (_CRATER_RADIUS + _RADIUS_PER_DENT * last_dents + _RADIUS_PER_EXTRA * _extra) * harder * player.stats.get_area_multiplier()
	_finish()
	landings += 1
	var hit: HitInfo = make_hit(aegis.get_answer_damage() * (_CRATER_WORTH + _WORTH_PER_DENT * last_dents) * harder, 9.0 + last_dents)
	hit.throws = true
	hit.lift = 0.6
	hit.impact_damage = hit.damage * 0.4
	KineticBlast.detonate(self, place, last_radius, hit)
	CraterMark.leave(self, place, last_radius)
	DustClouds.puff(self, place, 1.4)
	HitStop.stop(0.04)


func _finish() -> void:
	_is_flying = false
	_is_dropping = false
	(player.get_node("CrowdPush") as PlayerCrowdPush).ignored_by.erase(_WHO)
	if is_instance_valid(_horde):
		for serial in _carried:
			var index: int = _horde.agents.find(serial)
			if index != -1:
				_horde.bodies.set_on_floor(index)
	_carried.clear()
