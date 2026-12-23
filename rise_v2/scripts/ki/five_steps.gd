class_name FiveSteps
extends Node
## Palm Strike's Legendary. A struck normal enemy walks five more steps and
## drops dead. It still hunts the player, so its burst can be led into the
## crowd. A heavy enemy or a boss takes a hit from inside with each step.
##
##   steps.start(foe)      nothing happens if it is walking already
##   steps.get_walking()   the keys of those that walk

const _STEPS: int = 5
const _STEP_TIME: float = 0.55
const _INSIDE_SHARE: float = 0.4
const _SOURCE: StringName = &"five_steps"

var ability: Ability

## [steps left, seconds to the next, foe], by key.
var _walking: Dictionary = {}


func start(foe: Foe) -> void:
	if not _walking.has(foe.get_key()):
		_walking[foe.get_key()] = [_STEPS, _STEP_TIME, foe]


func get_walking() -> Dictionary:
	return _walking


func _physics_process(delta: float) -> void:
	for key: int in _walking.keys():
		var entry: Array = _walking[key]
		var foe: Foe = entry[2]
		if not foe.is_alive():
			_walking.erase(key)
			continue
		entry[1] -= delta
		if float(entry[1]) > 0.0:
			continue
		entry[0] = int(entry[0]) - 1
		entry[1] = _STEP_TIME
		_step(foe, int(entry[0]))
		if int(entry[0]) <= 0:
			_walking.erase(key)


func _step(foe: Foe, left: int) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var index: int = foe.get_index()
	var place: Vector3 = foe.get_position()
	KiFx.ring(ability, place, 0.7 + 0.15 * (_STEPS - left))
	if index == -1 or horde.is_agent_heavy(index):
		foe.strike(_make_hit(ability.value("damage") * _INSIDE_SHARE), Vector3.ZERO)
		return
	# Its burst must not run out on the way.
	if horde.status.ruptures.is_ruptured(index):
		horde.status.ruptures.rupture(index, _STEP_TIME * 2.0, 0.0)
	if left > 0:
		return
	var hit: HitInfo = _make_hit(horde.agents.healths[index] + 1.0)
	hit.damage = horde.agents.healths[index] + 1.0
	foe.strike(hit, Vector3.ZERO)
	Sfx.play(&"kill", -4.0)


func _make_hit(damage: float) -> HitInfo:
	var hit: HitInfo = ability.make_hit(HitInfo.Kind.BLUNT, damage, 0.0)
	hit.status = Status.Kind.NONE
	hit.is_secondary = true
	hit.source = _SOURCE
	return hit
