extends TraitRule
## Death Knell, a Soul passive. When a Marked heavy enemy dies, a bell tolls:
## every Marked normal enemy near loses a third of its full health, but never
## dies of it. Made by SoulRules.

const _RADIUS: float = 10.0
const _SHARE: float = 1.0 / 3.0
const _SOURCE: StringName = &"death_knell"

## Where heavy enemies died in the last tick.
var _tolls: PackedVector3Array = PackedVector3Array()


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_killed)


func _end() -> void:
	horde.agent_killed.disconnect(_on_killed)


func _on_killed(death: DeathInfo) -> void:
	if death.type != null and death.type.is_heavy and death.statuses & Status.flag(Status.Kind.MARKED):
		_tolls.append(death.position)


func _step(_delta: float) -> void:
	if _tolls.is_empty():
		return
	for place in _tolls:
		_toll(place)
	_tolls.clear()


func _toll(place: Vector3) -> void:
	var agents: HordeAgents = horde.agents
	var taken: float = 0.0
	for index in horde.status.marks.find_marked_near(place, _RADIUS):
		if horde.is_agent_heavy(index) or agents.healths[index] <= 1.0:
			continue
		# Taken straight off, because no bonus may make it deadly.
		var left: float = maxf(agents.healths[index] - agents.max_healths[index] * _SHARE, 1.0)
		taken += agents.healths[index] - left
		agents.healths[index] = left
		agents.flash_times[index] = MannequinSpec.FLASH_TIME * 0.5
	player.damage_log.record(_SOURCE, taken)
	SoulBell.toll(self, place, _RADIUS)
