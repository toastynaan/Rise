extends Ability
## The Ice Opens (Necromancy + Frost). Frozen normal enemies below half
## health split down the middle. Each dies, and a dead soldier steps out in
## a plate of ice. See IceOpens and IcePlates.
##
## Values read from the data file: cooldown, range, count (most soldiers),
## seconds (how long they fight), and damage and freeze, with which it hurts
## and freezes a few enemies when there is nobody to open.

const _BELOW: float = 0.5
const _FIRST: int = 4
const _WAIT: float = 0.6

## Above 0 while those it froze itself wait to be opened, whatever their
## health. Their serials.
var _wait: float = 0.0
var _own: Array[int] = []


func _physics_process(delta: float) -> void:
	super(delta)
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_open()


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or horde.status == null or IcePlates.of(self) == null:
		return false
	if _open():
		return true
	if not _freeze_some(horde):
		return false
	_wait = _WAIT
	return true


## Opens everyone who is ready. False if nobody is.
func _open() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	var agents: HordeAgents = horde.agents
	var ready: Array[int] = []
	for index in horde.status.ice.find_frozen_near(global_position, value("range", 13.0)):
		if ready.size() >= int(value("count", 8.0)):
			break
		if horde.is_agent_heavy(index) or agents.healths[index] <= 0.0:
			continue
		if agents.healths[index] < agents.max_healths[index] * _BELOW or agents.serials[index] in _own:
			ready.append(index)
	_own.clear()
	if ready.is_empty():
		return false
	var opens: IceOpens = IceOpens.new()
	opens.seconds = value("seconds", 8.0) * player.stats.get_duration_multiplier()
	for index in ready:
		opens.serials.append(agents.serials[index])
	opens.release(self)
	return true


## The weakest of those near are struck by the cold.
func _freeze_some(horde: HordeSim) -> bool:
	var agents: HordeAgents = horde.agents
	var near: Array[int] = []
	for index in horde.query_circle(global_position, value("range", 13.0)):
		if not horde.is_agent_heavy(index):
			near.append(index)
	near.sort_custom(func(a: int, b: int) -> bool: return agents.healths[a] < agents.healths[b])
	for index in near.slice(0, _FIRST):
		# It must not kill them: the soldier needs its statue.
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
		hit.damage = minf(hit.damage, agents.healths[index] * 0.5)
		_own.append(agents.serials[index])
		horde.status.ice.freeze(index, value("freeze", 2.5))
		FrostFx.ring(self, agents.positions[index], 1.0)
		horde.damage_agent(index, hit, Vector3.ZERO)
	return not near.is_empty()
