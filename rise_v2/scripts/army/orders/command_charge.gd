class_name CommandCharge
extends ArmyOrder
## Command, the Necromancer's skill: every summon charges one point and
## hits harder until the order ends. Nobody guards the player meanwhile.
##
## Trait handled here:
##   from_below   the army does not run. It sinks into the floor and
##                breaks out at the point

## Summons fight whatever stands this close to the point, in meters.
const _FIGHT_RADIUS: float = 5.5
const _PACE: float = 1.45
const _EMERGE_FORCE: float = 7.0
const _EMERGE_DAMAGE: float = 14.0

var damage_scale: float = 1.0

var _point: Vector3 = Vector3.ZERO
var _time_left: float = 0.0


func give(point: Vector3, seconds: float, new_damage_scale: float) -> void:
	_point = point
	_time_left = seconds
	damage_scale = new_damage_scale
	if army.has_trait(&"from_below"):
		_time_left += Summon.SINK_TIME + Summon.RISE_TIME
		for summon in army.summons:
			if summon.is_up() and not summon.is_led:
				_send_below(summon)


func is_active() -> bool:
	return _time_left > 0.0


func step(delta: float) -> void:
	_time_left = maxf(_time_left - delta, 0.0)


func get_place(summon: Summon) -> Vector3:
	if summon.aim.is_finite() and summon.aim.distance_to(_point) <= _FIGHT_RADIUS:
		if summon.type.attack != SummonType.Attack.RANGED:
			return summon.aim
	return _point + _get_offset(summon)


func get_pace() -> float:
	return _PACE


func _get_offset(summon: Summon) -> Vector3:
	var spread: float = 0.6 + sqrt(float(army.summons.size())) * 0.4
	return Vector3(cos(summon.home_angle), 0.0, sin(summon.home_angle)) * spread


func _send_below(summon: Summon) -> void:
	var place: Vector3 = _point + _get_offset(summon)
	if not army.horde.nav.is_walkable_at(place):
		place = _point
	place.y = army.horde.nav.height_at(place)
	var hit: HitInfo = army.make_hit(summon, _EMERGE_DAMAGE)
	hit.force = _EMERGE_FORCE
	hit.lift = 1.3
	hit.throws = true
	summon.emerge_hit = hit
	army.bones.dirt(summon.position, 4, 3.0)
	summon.sink(place)
