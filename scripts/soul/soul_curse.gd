class_name SoulCurse
extends RefCounted
## Borrowed Curse, the Twinsoul's Synergy step. Remembers the last state the
## player applied from another school, and leaves it at half strength on what
## the echo touches. Frozen is left as Chilled.
##
##   note(hit)         hears of every hit
##   leave_on(foe)

const _KEEP: float = 0.5

## [kind, seconds, power], or empty.
var _state: Array = []
var _carrier: CarriedStates


func _init(horde: HordeSim) -> void:
	_carrier = CarriedStates.new(horde)


func get_kind() -> int:
	return _state[0] if not _state.is_empty() else Status.Kind.NONE


func note(hit: HitInfo) -> void:
	if hit.school == Schools.School.SOUL or hit.is_double:
		return
	if hit.wounds > 0:
		_state = [Status.Kind.BLEEDING, 0.0, maxf(hit.wounds * _KEEP, 1.0)]
	elif hit.status == Status.Kind.FROZEN:
		_state = [Status.Kind.CHILLED, IceRules.MAX_FREEZE * _KEEP, IceRules.REFUSED_CHILL]
	elif hit.status != Status.Kind.NONE and hit.status != Status.Kind.MARKED:
		_state = [hit.status, hit.status_time, hit.status_power * _KEEP]


func leave_on(foe: Foe) -> void:
	if not _state.is_empty() and foe.is_alive():
		_carrier.give(foe, _state)
