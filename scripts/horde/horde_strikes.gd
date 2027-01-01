class_name HordeStrikes
extends RefCounted
## Real blows for the swarm. An enemy that reaches the player plants its
## feet, winds up, and strikes. The player can be gone by then. Owned by
## HordeSim (`horde.strikes`).
##
##   ask(&"slip", true)        a rule needs real blows. false when it ends
##   missed                    a blow found nobody. `foe` is who struck, or null
##   last_striker              who dealt the newest blow at the player, or null
##   cancel(index)             the blow it is winding up does not come
##   is_winding(index), get_winding()
##   turns                     how many normal enemies may strike at once.
##                             0 is no limit
##   delay_of, boss_delay_of   func(index) and func(enemy): seconds later
##
## With nobody asking, the swarm hurts by touch as it always did. That costs
## nothing more. The blows of bosses are heard of at all times: every one
## goes through EnemyAttacks.
##
## Misses are told at the end of the tick, so a handler may hit enemies.

signal missed(foe: Foe)

## Seconds from raising the arm to the blow.
const WINDUP: float = 0.16
## Seconds under a limit of turns: long enough to be seen and stopped.
const TURN_WINDUP: float = 0.55
## A turn passes on this long after the blow.
const _TURN_REST: float = 1.3
## How much further than touching a blow lands.
const _REACH: float = 0.75
const _HEIGHT_REACH: float = 1.6
## The most misses told in one tick.
const _MOST_MISSES: int = 12

var turns: int = 0
var last_striker: Foe
var delay_of: Callable
var boss_delay_of: Callable

var _sim: HordeSim
var _asked: Dictionary = {}
## Seconds until each blow lands, by serial.
var _windups: Dictionary = {}
## Seconds until each used turn is free again.
var _rests: Array[float] = []
var _misses: Array[Foe] = []


func _init(sim: HordeSim) -> void:
	_sim = sim


func ask(who: StringName, wants: bool) -> void:
	if wants:
		_asked[who] = true
	else:
		_asked.erase(who)


func is_winding(index: int) -> bool:
	return _windups.has(_sim.agents.serials[index])


## The enemies that are winding up now.
func get_winding() -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for serial: int in _windups:
		var index: int = _sim.agents.find(serial)
		if index != -1:
			found.append(index)
	return found


## Returns false if it was not winding up.
func cancel(index: int) -> bool:
	if not is_winding(index):
		return false
	_end(_sim.agents.serials[index], index)
	return true


func note_miss(foe: Foe) -> void:
	if _misses.size() < _MOST_MISSES:
		_misses.append(foe)


func get_boss_delay(enemy: BigEnemy) -> float:
	return boss_delay_of.call(enemy) if boss_delay_of.is_valid() else 0.0


## Before the swarm walks: whoever winds up stands still.
func hold() -> void:
	for serial: int in _windups:
		var index: int = _sim.agents.find(serial)
		if index != -1:
			_sim.agents.move_scales[index] = 0.0


## After the swarm has walked.
func step(steering: HordeSteering, player: Vector3, delta: float) -> void:
	steering.winds_up = not _asked.is_empty()
	for n in range(_rests.size() - 1, -1, -1):
		_rests[n] -= delta
		if _rests[n] <= 0.0:
			_rests.remove_at(n)
	for serial: int in _windups.keys():
		_wind(serial, steering, player, delta)
	for index in steering.strikers:
		_start(index)
	_tell_misses()


func _start(index: int) -> void:
	var agents: HordeAgents = _sim.agents
	var serial: int = agents.serials[index]
	if agents.healths[index] <= 0.0 or _windups.has(serial):
		return
	var windup: float = WINDUP
	if turns > 0 and not _sim.is_agent_heavy(index):
		if _count_turns() >= turns:
			return
		windup = TURN_WINDUP
	if delay_of.is_valid():
		windup += float(delay_of.call(index))
	_windups[serial] = windup


## Heavy enemies take no turn, so they are not counted.
func _count_turns() -> int:
	var count: int = _rests.size()
	for index in get_winding():
		if not _sim.is_agent_heavy(index):
			count += 1
	return count


func _wind(serial: int, steering: HordeSteering, player: Vector3, delta: float) -> void:
	var agents: HordeAgents = _sim.agents
	var index: int = agents.find(serial)
	if index == -1 or agents.healths[index] <= 0.0:
		_windups.erase(serial)
		return
	if agents.slows[index] <= 0.0 or agents.attack_scales[index] <= 0.0 or _sim.lost.is_lost(index):
		_end(serial, index)
		return
	_windups[serial] -= delta
	if _windups[serial] > 0.0:
		return
	_end(serial, index)
	agents.attack_cooldowns[index] = steering.attack_interval
	_strike(index, steering, player)


func _strike(index: int, steering: HordeSteering, player: Vector3) -> void:
	var agents: HordeAgents = _sim.agents
	var harm: float = agents.damages[index] * agents.attack_scales[index]
	if agents.numb_ends[index] > Engine.get_physics_frames():
		harm *= agents.numb_harms[index]
	if agents.status_flags[index] != 0:
		harm *= steering.state_damage_scale
	if harm <= 0.0:
		return
	last_striker = Foe.from_swarm(_sim, index)
	var place: Vector3 = agents.positions[index]
	var reach: float = agents.radii[index] + steering.player_radius + _REACH
	var is_near: bool = RiftSpots.flat_distance(place, player) <= reach and absf(place.y - player.y) < _HEIGHT_REACH
	if is_near and WrongTurnRift.swallows(_sim, last_striker, EnemyAttacks.Style.TOUCH):
		return
	if not is_near or not _sim.hurt_player(harm):
		note_miss(last_striker)


## The enemy walks on, and its turn passes to another after a while.
func _end(serial: int, index: int) -> void:
	_windups.erase(serial)
	_sim.bodies.refresh(index)
	if turns > 0 and not _sim.is_agent_heavy(index):
		_rests.append(_TURN_REST)


func _tell_misses() -> void:
	if _misses.is_empty():
		return
	var told: Array[Foe] = _misses
	_misses = []
	for foe in told:
		missed.emit(foe)
