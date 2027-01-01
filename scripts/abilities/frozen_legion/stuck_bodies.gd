class_name StuckBodies
extends RefCounted
## The Frozen enemies that stick to a Glacier Colossus (Bone Colossus,
## Frozen Legion). Up to eight for each giant. Each takes one blow for it,
## then falls off and dies. The Bone Colossus ability runs this.

const MOST: int = 8
const SOURCE: StringName = &"bone_colossus"
const _BEAT: float = 0.12
const _REACH: float = 0.75
const _CARRY_SPEED: float = 16.0
const _THROW: float = 7.0

var _army: ArmySim
## Serials by giant.
var _held: Dictionary = {}
var _wait: float = 0.0


func step(army: ArmySim, delta: float) -> void:
	if _army == null:
		_army = army
		army.guards.append(_take_blow)
	_wait -= delta
	if _wait <= 0.0:
		_wait = _BEAT
		for giant in army.summons:
			if giant.unit == ArmySim.Unit.COLOSSUS and giant.is_up():
				_gather(giant)
	for giant: Summon in _held.keys():
		if not giant.is_up() or not army.summons.has(giant):
			_let_go(giant)
		else:
			_carry(giant)


func get_count(giant: Summon) -> int:
	return (_held[giant] as Array).size() if _held.has(giant) else 0


func let_all_go() -> void:
	if _army == null or not is_instance_valid(_army):
		return
	_army.guards.erase(_take_blow)
	for giant: Summon in _held.keys():
		_let_go(giant)
	_army = null


func _gather(giant: Summon) -> void:
	var horde: HordeSim = _army.horde
	var bodies: Array = _held.get_or_add(giant, [])
	for index in horde.status.ice.find_frozen_near(giant.position, giant.body.radius + _REACH):
		if bodies.size() >= MOST:
			return
		if horde.is_agent_heavy(index) or horde.agents.throw_marks[index] & ForceThrows.Mark.CARRIED or horde.agents.healths[index] <= 0.0:
			continue
		bodies.append(horde.agents.serials[index])
		FrostFx.chips(_army, horde.agents.positions[index] + Vector3.UP)


## Holds them against its trunk, frozen for as long as they stick.
func _carry(giant: Summon) -> void:
	var agents: HordeAgents = _army.horde.agents
	var bodies: Array = _held[giant]
	var turn: Basis = Basis(Vector3.UP, giant.yaw)
	for n in range(bodies.size() - 1, -1, -1):
		var index: int = agents.find(bodies[n])
		if index == -1 or agents.healths[index] <= 0.0 or not _army.horde.status.ice.is_frozen(index):
			if index != -1:
				_army.horde.bodies.let_go(index)
			bodies.remove_at(n)
			continue
		var way: Vector3 = turn * Vector3.FORWARD.rotated(Vector3.UP, TAU * n / MOST + 0.4)
		var height: float = giant.size * (0.28 + 0.3 * (n % 2))
		_army.horde.bodies.carry(index, giant.position + way * giant.size * 0.34 + Vector3.UP * height, _CARRY_SPEED)
		agents.yaws[index] = atan2(-way.x, -way.z)
		var slot: int = index * Status.COUNT + Status.Kind.FROZEN
		agents.status_times[slot] = maxf(agents.status_times[slot], 0.4)


## One of the army's guards.
func _take_blow(giant: Summon, _striker: Foe) -> bool:
	if get_count(giant) == 0:
		return false
	var serial: int = (_held[giant] as Array).pop_back()
	var horde: HordeSim = _army.horde
	var index: int = horde.agents.find(serial)
	if index == -1:
		return false
	horde.bodies.set_on_floor(index)
	var hit: HitInfo = HitInfo.new()
	hit.damage = horde.agents.healths[index] * 2.0 + 1.0
	hit.force = _THROW
	hit.is_secondary = true
	hit.source = SOURCE
	hit.school = Schools.School.NECROMANCY
	horde.damage_agent(index, hit, (horde.agents.positions[index] - giant.position).slide(Vector3.UP).normalized())
	return true


func _let_go(giant: Summon) -> void:
	for serial: int in _held[giant]:
		var index: int = _army.horde.agents.find(serial)
		if index != -1:
			_army.horde.bodies.let_go(index)
	_held.erase(giant)
