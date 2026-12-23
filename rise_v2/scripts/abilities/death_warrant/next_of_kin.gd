class_name NextOfKin
extends RefCounted
## Next of Kin (Cleave, with Death Warrant). Right after a beheading Cleave
## strikes the enemy that is Condemned next, if the player is near it. A
## beheading by that strike does not call for another. Asked on every tick.

const REACH: float = 6.0
## A strike that took no head is forgotten after this many ticks.
const _PATIENCE: int = 20

var _seen: int = 0
var _own_until: int = -1


## Where Cleave should strike now. INF for nowhere.
func find(source: Node3D) -> Vector3:
	var rule: DeathWarrantRule = DeathWarrantRule.find(source)
	if rule == null or rule.passed_count == _seen:
		return Vector3.INF
	_seen = rule.passed_count
	var now: int = Engine.get_physics_frames()
	if now <= _own_until:
		_own_until = -1
		return Vector3.INF
	var next: Foe = rule.get_nearest(source.global_position, REACH)
	if next == null:
		return Vector3.INF
	_own_until = now + _PATIENCE
	return next.get_position()
