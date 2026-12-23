class_name GraveHands
extends ArmyRite
## What open graves do to the enemies that cross them.
##
## Traits handled here:
##   grasping_hands   hands reach out and hold up to three normal enemies
##                    for one second. The same one not again for three
##   iron_grip        they also hold heavy enemies, for half as long
##   tainted_ground   a tainted grave gives its status to whoever steps
##                    on it

## Each grave looks around once in this many ticks.
const _LOOK_TICKS: int = 6
const _REACH: float = 1.35
const _GREAT_REACH: float = 1.9
const _GRIPS: int = 3
const _HOLD_TIME: float = 1.0
const _HOLD_GUARD: float = 3.0
const _GRIPPED_REACH: float = 0.8
const _TAINT_TIME: float = 3.0
## What each status gets for its power, in the order of Status.Kind. See
## HordeStatus.apply().
const _TAINT_POWERS: Array[float] = [6.0, 0.35, 0.0, 10.0, 0.25, 2.0, 14.0]

var _tick: int = 0
## Where the hands hold someone, and until which tick.
var _gripped: PackedVector3Array = PackedVector3Array()
var _until: PackedInt32Array = PackedInt32Array()


func step(_delta: float) -> void:
	_tick += 1
	while not _until.is_empty() and _until[0] < _tick:
		_until.remove_at(0)
		_gripped.remove_at(0)
	var has_hands: bool = army.has_trait(&"grasping_hands")
	if not has_hands and not army.has_trait(&"tainted_ground"):
		return
	for n in army.graves.all.size():
		var grave: Grave = army.graves.all[n]
		if (n + _tick) % _LOOK_TICKS != 0 or not grave.is_open():
			continue
		var inside: PackedInt32Array = army.horde.query_circle(grave.position, _GREAT_REACH if grave.is_great else _REACH)
		if inside.is_empty():
			continue
		if grave.taint != Status.Kind.NONE:
			_give_taint(grave, inside)
		if has_hands:
			_grab(inside)


## True if a grave's hands hold an enemy at `place`.
func is_gripped(place: Vector3) -> bool:
	for spot in _gripped:
		if spot.distance_to(place) <= _GRIPPED_REACH:
			return true
	return false


func _give_taint(grave: Grave, inside: PackedInt32Array) -> void:
	var power: float = _TAINT_POWERS[grave.taint]
	if Status.scales_with_damage(grave.taint):
		power *= army.player.stats.get_summon_damage_multiplier()
	for index in inside:
		if not army.horde.status.has(index, grave.taint):
			army.horde.status.apply(index, grave.taint, _TAINT_TIME, power)


func _grab(inside: PackedInt32Array) -> void:
	var horde: HordeSim = army.horde
	var free: int = _GRIPS
	for index in inside:
		if horde.bodies.has(index, HordeBodies.Flag.HELD):
			free -= 1
	for index in inside:
		if free <= 0:
			return
		if horde.agents.hold_guards[index] > 0.0:
			continue
		var seconds: float = _HOLD_TIME
		if horde.is_agent_heavy(index):
			if not army.has_trait(&"iron_grip"):
				continue
			seconds *= 0.5
		if not horde.bodies.hold(index, seconds, _HOLD_GUARD):
			continue
		free -= 1
		var place: Vector3 = horde.get_agent_position(index)
		army.sprouts.hands(place, 0.38, 3, seconds * 0.8, 0.8)
		_gripped.append(place)
		_until.append(_tick + ceili(seconds * Engine.physics_ticks_per_second))
