class_name KiFloor
extends RefCounted
## Knocked down: a normal enemy lies on the floor for a second and cannot
## attack. Heavy enemies and bosses stay up.
##
##   KiFloor.knock_down(horde, index, 1.0)           false if it stays up
##   KiFloor.knock_down_near(self, place, 8.0, 1.0)  all in a circle
##   KiFloor.is_down(horde, index)
##
## Unlike HordeBodies.put_down() it does not ask when the enemy last lay
## there. Each power that knocks down has a limit of its own.

## No other rule may put it down for this long after it has stood up.
const _GUARD: float = 1.0


static func knock_down(horde: HordeSim, index: int, seconds: float) -> bool:
	var agents: HordeAgents = horde.agents
	if agents.healths[index] <= 0.0 or horde.is_agent_heavy(index):
		return false
	if agents.body_flags[index] & HordeBodies.Flag.HELPLESS:
		return false
	agents.down_guards[index] = 0.0
	horde.bodies.put_down(index, seconds)
	agents.down_guards[index] = seconds + _GUARD
	return true


## Returns how many went down.
static func knock_down_near(source: Node, place: Vector3, radius: float, seconds: float) -> int:
	var horde: HordeSim = HordeSim.find(source)
	var count: int = 0
	if horde != null:
		for index in horde.query_circle(place, radius):
			if knock_down(horde, index, seconds):
				count += 1
	return count


static func is_down(horde: HordeSim, index: int) -> bool:
	return horde.agents.body_flags[index] & HordeBodies.Flag.DOWN != 0
