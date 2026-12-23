extends TraitRule
## Grave Call (Summoner). Every so many kills a skeleton climbs up where the
## last enemy fell and fights for a while.

const _KILLS: float = 40.0
const _BETTER_KILLS: float = 20.0
const _LIFE: float = 15.0
## A late build kills hundreds in a moment, so there is a shortest wait.
const _GAP: float = 1.0

var _count: int = 0
var _wait: float = 0.0


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_killed)


func _step(delta: float) -> void:
	_wait -= delta


func _on_killed(death: DeathInfo) -> void:
	_count += 1
	var army: ArmySim = ArmySim.find(self)
	if army == null or _wait > 0.0 or _count < int(grade(_KILLS, _BETTER_KILLS)):
		return
	if not horde.nav.is_walkable_at(death.position):
		return
	_count = 0
	_wait = _GAP
	army.raise_passing(death.position, _LIFE, &"grave_call")
