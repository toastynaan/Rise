extends TraitRule
## Death's Due, the Soulreaper's Mythic step. A normal enemy that has been
## Fading for two seconds dies by itself. Made by SoulRules.

const _TIME: float = 2.0
const _PER_TICK: int = 10
const _SOURCE: StringName = &"deaths_due"


func _step(_delta: float) -> void:
	var marks: MarkRules = horde.status.marks
	var agents: HordeAgents = horde.agents
	var taken: int = 0
	for index in marks.fading:
		if taken >= _PER_TICK:
			return
		if index >= agents.count or agents.fade_times[index] < _TIME or horde.is_agent_heavy(index) or not marks.is_fading(index):
			continue
		marks.kill(index, _SOURCE, Vector3.ZERO, 0.0)
		taken += 1
