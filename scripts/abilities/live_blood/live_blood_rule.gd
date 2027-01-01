class_name LiveBloodRule
extends TraitRule
## The rule of the Live Blood Fusion (Blood + Lightning). Runs while the
## player has the "live_blood" trait. See LightningRules.
##
## Lightning that strikes an enemy standing in spilled blood also strikes
## every enemy standing in blood within REACH, up to MOST. What the blood
## carries is a side effect: it discharges nobody and is not carried again.
##
## One enemy is struck through the blood at most once in REST_TICKS, so an
## attack that strikes a whole crowd at once does not strike it twenty times.

const REACH: float = 8.0
const MOST: int = 12
const REST_TICKS: int = 24
const SOURCE: StringName = &"live_blood"
const _DAMAGE_SHARE: float = 0.55
const _RUNS_PER_TICK: int = 2
const _MOST_WAITING: int = 6
const _SHOCK_TIME: float = 4.0
const _LEAST_POWER: float = 4.0
const _SELF: float = 0.35

## Counted for tests.
var carried_count: int = 0

## Strikes to carry on in the next tick: [place, damage, arc damage].
var _waiting: Array[Array] = []
## The tick from which each enemy can be struck again, by key.
var _rests: Dictionary = {}


func _on_horde_ready() -> void:
	horde.status.shock.struck.connect(_on_struck)


func _end() -> void:
	horde.status.shock.struck.disconnect(_on_struck)


func _on_struck(place: Vector3, hit: HitInfo) -> void:
	if _waiting.size() < _MOST_WAITING and SpilledBlood.of(horde).is_wet(place):
		_waiting.append([place, hit.damage * _DAMAGE_SHARE, maxf(hit.status_power, _LEAST_POWER)])


func _step(_delta: float) -> void:
	for n in mini(_waiting.size(), _RUNS_PER_TICK):
		var run: Array = _waiting.pop_front()
		_carry(run[0], run[1], run[2])
	if Engine.get_physics_frames() % 120 == 0:
		_forget_rested()


func _carry(from: Vector3, damage: float, power: float) -> void:
	var hit: HitInfo = HitInfo.new()
	hit.damage = damage
	hit.school = Schools.School.LIGHTNING
	hit.is_secondary = true
	hit.source = SOURCE
	hit.status = Status.Kind.SHOCKED
	hit.status_time = _SHOCK_TIME
	hit.status_power = power
	var struck: int = 0
	for foe in _find_standing(from):
		var to: Vector3 = foe.get_position()
		_rests[foe.get_key()] = Engine.get_physics_frames() + REST_TICKS
		var bend: Vector3 = (from + to) * 0.5 + Vector3(randf_range(-0.6, 0.6), 0.16, randf_range(-0.6, 0.6))
		LightningBolts.draw(horde, from + Vector3.UP * 0.16, bend, 0.3, 0.24, 0.5, BloodCurrent.TINT)
		LightningBolts.draw(horde, bend, to + Vector3.UP * 0.16, 0.26, 0.24, 0.5, BloodCurrent.TINT)
		LightningBolts.draw(horde, to + Vector3.UP * 0.1, to + Vector3.UP * 1.5, 0.24, 0.2, 0.3)
		foe.strike(hit, Vector3.ZERO)
		struck += 1
	if struck > 0:
		LightningFx.sparks(horde, from + Vector3.UP * 0.2)
		LightningFx.flash(horde, from, REACH, 0.6)
		carried_count += struck


## The nearest ones that stand in blood and have rested.
func _find_standing(from: Vector3) -> Array[Foe]:
	var blood: SpilledBlood = SpilledBlood.of(horde)
	var now: int = Engine.get_physics_frames()
	var found: Array[Foe] = []
	for foe in LightningTargets.around(horde, from, REACH):
		var place: Vector3 = foe.get_position()
		if int(_rests.get(foe.get_key(), 0)) <= now and place.distance_to(from) > _SELF and blood.is_wet(place) and foe.is_alive():
			found.append(foe)
	if found.size() > MOST:
		found.sort_custom(func(a: Foe, b: Foe) -> bool:
			return a.get_position().distance_squared_to(from) < b.get_position().distance_squared_to(from))
		found.resize(MOST)
	return found


func _forget_rested() -> void:
	for key: int in _rests.keys():
		if int(_rests[key]) <= Engine.get_physics_frames():
			_rests.erase(key)
