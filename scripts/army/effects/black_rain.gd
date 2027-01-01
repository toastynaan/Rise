class_name BlackRain
extends RefCounted
## Black Rain, Shadow Archer's Legendary tier. On every fifth shot all
## archers fire into the air together. Two seconds later a band of shadow
## arrows falls across the thickest group.
##
## Owned by ArmyCombat, which reports every shot with count_shot().

const _EVERY: int = 5
const _DELAY: float = 1.6
## The band falls bit by bit from one end to the other, in seconds.
const _FALL_TIME: float = 0.5
const _LENGTH: float = 14.0
const _WIDTH: float = 5.0
const _STEPS: int = 7
const _ARROWS_PER_STEP: int = 7
## The damage of one spot, in arrows, for each archer that shot. Capped.
const _DAMAGE_PER_ARCHER: float = 0.5
const _MAX_ARCHERS: int = 8
const _RANGE: float = 18.0

var _army: ArmySim
var _shots: int = 0
var _age: float = -1.0
var _steps_done: int = 0
var _center: Vector3 = Vector3.ZERO
var _along: Vector3 = Vector3.RIGHT
var _hit: HitInfo


func _init(army: ArmySim) -> void:
	_army = army


## Counts a shot of the archers. Returns true if it was the volley: then
## the arrow has gone up and must not be shot at the target.
func count_shot(hit: HitInfo) -> bool:
	if _age >= 0.0:
		return false
	_shots += 1
	var archers: Array[Summon] = []
	for summon in _army.summons:
		if summon.unit == ArmySim.Unit.ARCHER and summon.is_up():
			archers.append(summon)
	if _shots < _EVERY * archers.size():
		return false
	var target: Vector3 = Targeting.densest(_army, _army.player.global_position, _RANGE, 4.0)
	if not Targeting.found(target):
		return false
	_shots = 0
	_age = 0.0
	_steps_done = 0
	_center = target
	var way: Vector3 = target - _army.player.global_position
	way.y = 0.0
	_along = way.normalized().cross(Vector3.UP) if way.length() > 0.1 else Vector3.RIGHT
	_hit = hit
	_hit.damage *= 1.0 + _DAMAGE_PER_ARCHER * mini(archers.size(), _MAX_ARCHERS)
	for archer in archers:
		archer.strike_age = 0.0
		archer.attack_wait = archer.type.attack_interval
		for n in 3:
			_army.arrows.shoot_up(archer.position + Vector3.UP * 1.5)
	Sfx.play(&"spell", -4.0)
	return true


func step(delta: float) -> void:
	if _age < 0.0:
		return
	_age += delta
	while _steps_done < _STEPS and _age >= _DELAY + _FALL_TIME * _steps_done / _STEPS:
		_fall()
		_steps_done += 1
	if _steps_done >= _STEPS:
		_age = -1.0


## One part of the band comes down.
func _fall() -> void:
	var share: float = (_steps_done + 0.5) / _STEPS - 0.5
	var place: Vector3 = _center + _along * _LENGTH * share
	var nav: NavGrid = _army.horde.nav
	if not nav.is_walkable_at(place):
		return
	place.y = nav.height_at(place)
	var across: Vector3 = _along.cross(Vector3.UP)
	for n in _ARROWS_PER_STEP:
		_army.arrows.drop(place + across * randf_range(-0.5, 0.5) * _WIDTH + _along * randf_range(-1.0, 1.0))
	Hits.circle(_army, place, _WIDTH * 0.5, _hit)
	GraveFlash.spawn(Level.of(_army), place, _WIDTH * 0.45, 0.4)
	Sfx.play(&"arrow", -4.0)
