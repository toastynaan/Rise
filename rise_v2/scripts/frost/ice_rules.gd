class_name IceRules
extends RefCounted
## Everything about Chilled, Frozen and Brittle enemies. Owned by
## HordeStatus (`horde.status.ice`).
##
##   var ice: IceRules = IceRules.find(self)
##   ice.count_frozen()                how many swarm enemies are Frozen
##   ice.find_frozen_near(place, 6.0)  their indices, good for this tick
##   ice.find_chilled_near(place, 6.0)
##   ice.is_frozen(index)  is_chilled(index)  is_brittle(index)
##   ice.freeze(index, 2.0)            true if it is Frozen or Brittle now
##   ice.chill(index, 2.0, 0.4)        seconds, share of speed lost
##   ice.thaw(index)
##   ice.freeze_boss(enemy, 2.0)       ice.chill_boss(enemy, 2.0, 0.4)
##   ice.get_ice(index)  get_boss_ice(enemy)   the BrittleIce, or null
##   ice.break_ice(index)  break_boss_ice(enemy)
##
## The Thaw rules live here, so nobody can get around them:
##   A freeze is not renewed while it lasts, and lasts 5 seconds at most.
##   An enemy that thawed is only Chilled by a freeze for 4 seconds.
##   MAX_FROZEN enemies are Frozen at once. Pass `ignores_limit` to go over.
##   Heavy enemies and bosses turn Brittle. See BrittleIce.
##
## Passives and class steps set the numbers under "Set by FrostRules". What
## it looks like is in IcedBodies and the mannequin shader.

const MAX_FREEZE: float = 5.0
const THAW_GUARD: float = 4.0
const MAX_FROZEN: int = 100
## The slow of a freeze that only chills.
const REFUSED_CHILL: float = 0.5
const _FROZEN: int = 1 << Status.Kind.FROZEN
const _CHILLED: int = 1 << Status.Kind.CHILLED
## Where the look of the ice starts in the shader's limb mask: four bits for
## how much, three for the cracks.
const LOOK_SHIFT: int = 15
const CRACK_SHIFT: int = 19
const FULL_LOOK: int = 15 << LOOK_SHIFT
const _LOOK_RISE: float = 5.0
const _LOOK_FALL: float = 1.8

## Made anew every tick. An enemy may have died since: check its health.
var frozen: PackedInt32Array = PackedInt32Array()
var chilled: PackedInt32Array = PackedInt32Array()

## The rule of the Cold Steel Fusion. Null without it.
var steel: ColdSteelRule

# Set by FrostRules.
## Preserved: other states do not run out in the ice.
var preserves: bool = false
## Preserved, upgraded: a freeze on an enemy with another school's state
## lasts this many times as long.
var kept_freeze: float = 1.0
## One Block: the share of a hit that others in the block feel. 0 is off.
var block_share: float = 0.0
## One Block also takes in Brittle enemies.
var block_takes_brittle: bool = false

var _sim: HordeSim
var _status: HordeStatus
var _view: IcedBodies
var _frozen_count: int = 0
## The ice on heavy enemies and bosses.
var _coats: BrittleCoats
## The enemies that are frozen together.
var _blocks: FrozenBlocks


static func find(node: Node) -> IceRules:
	var horde: HordeSim = HordeSim.find(node)
	if horde == null or horde.status == null:
		return null
	return horde.status.ice


func _init(sim: HordeSim, status: HordeStatus) -> void:
	_sim = sim
	_status = status
	_coats = BrittleCoats.new(sim, status)
	_blocks = FrozenBlocks.new(sim, self)


func count_frozen() -> int:
	return _frozen_count


func is_frozen(index: int) -> bool:
	return _sim.agents.status_flags[index] & _FROZEN != 0


func is_chilled(index: int) -> bool:
	return _sim.agents.status_flags[index] & _CHILLED != 0


func is_brittle(index: int) -> bool:
	return _coats.has(_sim.agents.serials[index])


## Frozen or Brittle.
func is_iced(index: int) -> bool:
	return is_frozen(index) or is_brittle(index)


func find_frozen_near(place: Vector3, radius: float) -> PackedInt32Array:
	return _find_with(place, radius, _FROZEN)


func find_chilled_near(place: Vector3, radius: float) -> PackedInt32Array:
	return _find_with(place, radius, _CHILLED)


## Freezes an enemy, or makes a heavy one Brittle. An enemy that cannot be
## Frozen now is Chilled, and the answer is false.
func freeze(index: int, seconds: float, ignores_limit: bool = false) -> bool:
	var agents: HordeAgents = _sim.agents
	if agents.healths[index] <= 0.0 or is_frozen(index):
		return false
	if _sim.is_agent_heavy(index):
		if make_brittle(index, seconds) != null:
			return true
		if not is_brittle(index):
			chill(index, seconds, REFUSED_CHILL)
		return false
	if not can_freeze(index) or (_frozen_count >= MAX_FROZEN and not ignores_limit):
		chill(index, seconds, REFUSED_CHILL)
		return false
	_frozen_count += 1
	if kept_freeze > 1.0 and _has_other_state(index):
		seconds *= kept_freeze
	_status.put(index, Status.Kind.FROZEN, minf(seconds, MAX_FREEZE), 0.0)
	return true


func _has_other_state(index: int) -> bool:
	for kind in Status.COUNT:
		if not Status.is_frost(kind) and _status.has(index, kind):
			return true
	return false


## False while an enemy has thawed too recently.
func can_freeze(index: int) -> bool:
	return Engine.get_physics_frames() >= _sim.agents.thaw_ticks[index]


func chill(index: int, seconds: float, share: float) -> void:
	_status.put(index, Status.Kind.CHILLED, seconds, share)


func thaw(index: int) -> void:
	_status.clear(index, Status.Kind.FROZEN)


func freeze_boss(enemy: BigEnemy, seconds: float) -> bool:
	if make_boss_brittle(enemy, seconds) != null:
		return true
	if get_boss_ice(enemy) == null:
		chill_boss(enemy, seconds, REFUSED_CHILL)
	return false


func chill_boss(enemy: BigEnemy, seconds: float, share: float) -> void:
	enemy.status.put(Status.Kind.CHILLED, seconds, share)


## Lets ice grow over a heavy enemy. Null if it has ice already, or had some
## too recently.
func make_brittle(index: int, seconds: float) -> BrittleIce:
	return _coats.cover(index, minf(seconds, MAX_FREEZE))


func make_boss_brittle(enemy: BigEnemy, seconds: float) -> BrittleIce:
	return _coats.cover_boss(enemy, minf(seconds, MAX_FREEZE))


## True if a freeze would freeze this enemy, or turn it Brittle, now.
func can_ice(foe: Foe) -> bool:
	var index: int = foe.get_index()
	if index != -1 and not _sim.is_agent_heavy(index):
		return can_freeze(index) and not is_frozen(index)
	return _coats.can_cover(foe.get_key())


func has_brittle() -> bool:
	return not _coats.is_empty()


func get_ice(index: int) -> BrittleIce:
	return _coats.find(_sim.agents.serials[index])


func get_boss_ice(enemy: BigEnemy) -> BrittleIce:
	return _coats.find(-enemy.get_instance_id())


## Breaks the ice at once. `strength` multiplies what is stored. The limit on
## one break always holds. False if there was no ice.
func break_ice(index: int, strength: float = 1.0) -> bool:
	return _coats.shatter(_sim.agents.serials[index], strength)


func break_boss_ice(enemy: BigEnemy, strength: float = 1.0) -> bool:
	return _coats.shatter(-enemy.get_instance_id(), strength)


## What the ice leaves of an enemy's speed.
func get_pace(index: int) -> float:
	var ice: BrittleIce = get_ice(index)
	return ice.pace if ice != null else 1.0


## The enemies frozen into one block with `index`, itself left out. Swarm
## enemies only, `most` at most.
func get_block(index: int, most: int = FrozenBlocks.OTHERS) -> PackedInt32Array:
	return _blocks.get_block(index, most)


## Called for every hit once its damage is known.
func note_damage(index: int, hit: HitInfo, damage: float) -> void:
	var ice: BrittleIce = get_ice(index)
	if ice != null:
		ice.stored += damage * ice.share
	if block_share > 0.0 and not hit.is_secondary and damage > 0.0:
		_blocks.book(index, hit)


func note_boss_damage(enemy: BigEnemy, damage: float) -> void:
	var ice: BrittleIce = get_boss_ice(enemy)
	if ice != null:
		ice.stored += damage * ice.share


## Called by HordeStatus when a freeze ends, for any reason.
func on_thaw(index: int) -> void:
	_sim.agents.thaw_ticks[index] = Engine.get_physics_frames() + ceili(THAW_GUARD * Engine.physics_ticks_per_second)


## Called by HordeStatus when an enemy dies, before it leaves the arrays.
func on_death(index: int, death: DeathInfo) -> void:
	death.iced = is_iced(index)
	if death.iced:
		death.missing |= FULL_LOOK
	_coats.drop(_sim.agents.serials[index])


func step(delta: float) -> void:
	_sort_enemies(delta)
	_coats.step(delta, preserves)
	_blocks.step()
	if steel != null:
		steel.paint()
	if _view == null and (not frozen.is_empty() or has_brittle()):
		_view = IcedBodies.new()
		_view.horde = _sim
		Level.of(_sim).add_child(_view)


## Writes down who is Chilled and Frozen, and lets the frost on each body
## grow or melt.
func _sort_enemies(delta: float) -> void:
	var agents: HordeAgents = _sim.agents
	var flags: PackedInt32Array = agents.status_flags
	var frosts: PackedFloat32Array = agents.frosts
	frozen.clear()
	chilled.clear()
	for i in agents.count:
		var held: int = flags[i] & (_FROZEN | _CHILLED)
		if held == 0 and frosts[i] <= 0.0:
			agents.chill_ages[i] = 0.0
			continue
		var goal: float = 0.0
		if held & _CHILLED:
			chilled.append(i)
			agents.chill_ages[i] += delta
			goal = 0.2 + 0.35 * agents.status_powers[i * Status.COUNT + Status.Kind.CHILLED]
		else:
			agents.chill_ages[i] = 0.0
		if held & _FROZEN:
			frozen.append(i)
			goal = 1.0
		var rate: float = _LOOK_RISE if goal > frosts[i] else _LOOK_FALL
		frosts[i] = move_toward(frosts[i], goal, rate * delta)
		agents.ice_looks[i] = ceili(frosts[i] * 15.0) << LOOK_SHIFT
	_frozen_count = frozen.size()


func _find_with(place: Vector3, radius: float, flag: int) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for index in _sim.query_circle(place, radius):
		if _sim.agents.status_flags[index] & flag:
			result.append(index)
	return result
