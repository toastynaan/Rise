class_name Encircle
extends ArmyOrder
## Encircle, a step of the Necromancer. Every 15 seconds, if ten warriors
## stand, they run around the thickest group and close in. For four
## seconds the normal enemies inside cannot leave the ring.
##
## Traits handled here:
##   encircle   the ring itself
##   no_rest    a summon that falls while the ring holds gets up again at
##              once, for free. Once each

const _EVERY: float = 15.0
const _MIN_WARRIORS: int = 10
const _CLOSE_TIME: float = 1.1
const _HOLD_TIME: float = 4.0
const _WIDE: float = 6.5
const _TIGHT: float = 3.6
const _TURN_SPEED: float = 0.5
const _INWARD_SPEED: float = 5.0
const _RANGE: float = 13.0

var _wait: float = _EVERY * 0.4
## Seconds since the ring began, or -1.
var _age: float = -1.0
var _center: Vector3 = Vector3.ZERO
var _turn: float = 0.0
## Each warrior's place on the ring, as an angle.
var _angles: Dictionary = {}
var _marks_shown: bool = false


func is_active() -> bool:
	return _age >= 0.0


func get_pace() -> float:
	return 1.9


func is_strict() -> bool:
	return _age < _CLOSE_TIME


func step(delta: float) -> void:
	if _age < 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_wait = 1.0
			_try_begin()
		return
	_age += delta
	_turn += _TURN_SPEED * delta
	if _age >= _CLOSE_TIME:
		if not _marks_shown:
			_marks_shown = true
			GraveFlash.spawn(Level.of(army), _center, _TIGHT + 0.6, 1.0)
			Sfx.play(&"well", -4.0)
		_keep_inside()
	if _age >= _CLOSE_TIME + _HOLD_TIME:
		_age = -1.0
		_angles.clear()


func get_place(summon: Summon) -> Vector3:
	if not _angles.has(summon):
		return Vector3.INF
	var angle: float = _angles[summon] + _turn
	var place: Vector3 = _center + Vector3(cos(angle), 0.0, sin(angle)) * _get_radius()
	if not army.horde.nav.is_walkable_at(place):
		return _center + Vector3(cos(angle), 0.0, sin(angle)) * _TIGHT * 0.6
	return place


func catches_fall(summon: Summon) -> bool:
	if not is_active() or summon.has_returned or summon.is_passing() or not army.has_trait(&"no_rest"):
		return false
	summon.has_returned = true
	summon.health = summon.max_health
	summon.grips.clear()
	army.bones.burst(summon.position, 6, Vector3.UP * 3.0, summon.size)
	summon.rise(summon.position)
	army.sprouts.hands(summon.position, 0.5, 4, 0.5)
	return true


func _get_radius() -> float:
	return lerpf(_WIDE, _TIGHT, smoothstep(0.4, 1.0, _age / _CLOSE_TIME))


func _try_begin() -> void:
	if not army.has_trait(&"encircle"):
		return
	var warriors: Array[Summon] = army.get_warriors()
	if warriors.size() < _MIN_WARRIORS:
		return
	var center: Vector3 = Targeting.densest(army, army.player.global_position, _RANGE, _TIGHT)
	if not Targeting.found(center):
		return
	_center = center
	_age = 0.0
	_wait = _EVERY
	_turn = 0.0
	_marks_shown = false
	for summon in army.summons:
		summon.has_returned = false
	# In the order they stand around the group, so no two cross.
	warriors.sort_custom(func(a: Summon, b: Summon) -> bool:
		return _angle_of(a) < _angle_of(b))
	for n in warriors.size():
		_angles[warriors[n]] = _angle_of(warriors[0]) + TAU * n / warriors.size()


func _angle_of(summon: Summon) -> float:
	return atan2(summon.position.z - _center.z, summon.position.x - _center.x)


## Turns back every normal enemy that reaches the ring from inside.
func _keep_inside() -> void:
	var agents: HordeAgents = army.horde.agents
	var ring: float = _get_radius()
	for index in army.horde.query_circle(_center, ring + 0.2):
		var x: float = _center.x - agents.positions[index].x
		var z: float = _center.z - agents.positions[index].z
		var distance: float = sqrt(x * x + z * z)
		if distance > ring - 0.9 and not army.horde.is_agent_heavy(index):
			agents.knock_x[index] = x / distance * _INWARD_SPEED
			agents.knock_z[index] = z / distance * _INWARD_SPEED
