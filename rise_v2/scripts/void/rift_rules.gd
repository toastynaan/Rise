class_name RiftRules
extends RefCounted
## Everything the Void school does to the swarm: it moves enemies and leaves
## them Corrupted. Find it with RiftRules.find(self), or as
## `horde.status.rift`.
##
## Moving. Only normal enemies are ever moved.
##   relocate(index, place)      it vanishes and stands there. Once every two
##                               seconds for one enemy. True if it went
##   send_back(index)            relocates it to the back of the crowd
##   fold(index, place, hold)    the floor folds away under it: a quick slide.
##                               It then stays there for `hold` seconds
##   pack(indices, center, hold) folds many into one tight pile
##   gather(center, radius)      who in a circle can be folded
## All of them end on open floor with a way to the player. See RiftSpots.
## Something heavy that would have been moved is burdened instead: burden(),
## burden_boss(). Or let burden_tough() find all of them in a circle.
##
## `moved` is sent once a tick with everyone who was moved since the last.
## was_moved(index) is true for two seconds after a move.
##
## Corruption. The strongest share counts. Unravel, a burden and Rift
## Prison add to it, and get_share() stops at MOST_EXTRA together.
##   corrupt(index, seconds, share), corrupt_boss(enemy, seconds, share)
##   get_share(index), is_corrupted(index)
##
## `hit_listeners` hear of every hit on the swarm that is not a side effect:
## func(index: int, hit: HitInfo). They must not deal damage at once.
## `hit_way` is the way that hit travels.
##
## `settlers` are called at the end of every tick of the swarm. Something that
## must have the last word on where an enemy stands adds itself there.
##
## Owned by HordeStatus. VoidRules, on the player, sets the switches.

signal moved(moves: Array[RiftMove])

const AGAIN_AFTER: float = 2.0
const MOST_EXTRA: float = 0.6
const BURDEN: float = 0.1
const BURDEN_TIME: float = 4.0
const FOLD_TIME: float = 0.16
const PILE_SPACING: float = 0.34
const _LOST_TIME: float = 1.0
const _MOST_FOLDS: int = 220
const _MOST_MARKS: int = 26
const _PRUNE_TICKS: int = 120
const _CORRUPTED: int = 1 << Status.Kind.CORRUPTED
const _STUCK: int = HordeBodies.Flag.STANDING | HordeBodies.Flag.HANGING


## An enemy on a stretch of floor that is folding away.
class Fold:
	var serial: int
	var from: Vector3
	var to: Vector3
	var last: Vector3
	var age: float = 0.0
	var hold: float = 0.0


## Lost: a relocated enemy looks around for a second.
var loses_them: bool = false
## Carrier: a relocated enemy passes on what other schools did to it.
var carries_states: bool = false
var hit_listeners: Array[Callable] = []
var hit_way: Vector3 = Vector3.ZERO
## Called with delta after everybody has moved, to put some of them right.
var settlers: Array[Callable] = []

## Enemies inside every RiftStore. They still belong to the crowd, so the
## spawner makes nobody in their place.
var held_count: int = 0

var _sim: HordeSim
var _status: HordeStatus
var _moves: Array[RiftMove] = []
## The tick on which each enemy was last relocated, and last moved at all.
var _relocated_at: Dictionary = {}
var _moved_at: Dictionary = {}
## The tick until which each is burdened, and until which its Corruption
## counts twice. Bosses are here by their instance id, made negative.
var _burden_ends: Dictionary = {}
var _double_ends: Dictionary = {}
var _folds: Dictionary = {}
var _carried: RiftCarrier
var _tick: int = 0
var _marks: int = 0


static func find(node: Node) -> RiftRules:
	var horde: HordeSim = HordeSim.find(node)
	return horde.status.rift if horde != null and horde.status != null else null


func _init(sim: HordeSim, status: HordeStatus) -> void:
	_sim = sim
	_status = status
	_carried = RiftCarrier.new(sim)


# --- Moving -----------------------------------------------------------------

## True if Void may fold this enemy.
func can_fold(index: int) -> bool:
	var agents: HordeAgents = _sim.agents
	if agents.healths[index] <= 0.0 or _sim.is_agent_heavy(index) or agents.body_flags[index] & _STUCK:
		return false
	return agents.throw_marks[index] & (ForceThrows.Mark.CARRIED | ForceThrows.Mark.WAITING) == 0


## True if it may also be relocated now.
func can_relocate(index: int) -> bool:
	return can_fold(index) and _is_past(_relocated_at.get(_sim.agents.serials[index], -100000), AGAIN_AFTER)


## `is_free` is for the few rules that may relocate one enemy more often.
func relocate(index: int, place: Vector3, is_free: bool = false) -> bool:
	if not place.is_finite() or not (can_fold(index) if is_free else can_relocate(index)):
		return false
	var spot: Vector3 = RiftSpots.find_open(_sim, place)
	if not spot.is_finite():
		return false
	var from: Vector3 = _sim.agents.positions[index]
	_folds.erase(_sim.agents.serials[index])
	_sim.bodies.set_on_floor(index)
	_put(index, spot, spot)
	_relocated_at[_sim.agents.serials[index]] = _tick
	_note(index, from, spot, true)
	if _marks < _MOST_MARKS:
		_marks += 1
		VoidFx.blink(_sim, from, spot)
	if loses_them:
		_sim.lost.lose(index, _LOST_TIME)
	return true


func send_back(index: int) -> bool:
	return can_relocate(index) and relocate(index, RiftSpots.find_back(_sim, _sim.agents.positions[index]))


func fold(index: int, place: Vector3, hold: float = 0.0) -> bool:
	if not place.is_finite() or _folds.size() >= _MOST_FOLDS or not can_fold(index):
		return false
	var spot: Vector3 = RiftSpots.find_open(_sim, place, 2.0)
	if not spot.is_finite():
		return false
	var entry: Fold = Fold.new()
	entry.serial = _sim.agents.serials[index]
	entry.from = _sim.agents.positions[index]
	entry.to = spot
	entry.hold = hold
	# It must never slide through a wall. There it skips.
	if not _sim.nav.has_clear_line(entry.from, spot):
		entry.age = FOLD_TIME
	entry.last = entry.from if entry.age == 0.0 else spot
	if _sim.agents.body_flags[index] & HordeBodies.Flag.FLYING:
		_sim.bodies.set_on_floor(index)
	_folds[entry.serial] = entry
	_note(index, entry.from, spot, false)
	return true


## Folds enemies into one pile and returns their serials. `first` is the
## place in the pile where these begin.
func pack(indices: PackedInt32Array, center: Vector3, hold: float = 0.0, first: int = 0, spacing: float = PILE_SPACING) -> Array[int]:
	var serials: Array[int] = []
	for index in indices:
		if fold(index, center + RiftSpots.slot(first + serials.size(), spacing), hold):
			serials.append(_sim.agents.serials[index])
	return serials


## Those in a circle that can be folded, `most` of them at most.
func gather(center: Vector3, radius: float, most: int = 200) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for index in _sim.query_circle(center, radius):
		if found.size() >= most:
			break
		if can_fold(index):
			found.append(index)
	return found


func is_folding(index: int) -> bool:
	return _folds.has(_sim.agents.serials[index])


## Lets go of an enemy that is being folded or held in a pile.
func release(index: int) -> void:
	_folds.erase(_sim.agents.serials[index])


## True for `seconds` after Void has moved this enemy.
func was_moved(index: int, seconds: float = AGAIN_AFTER) -> bool:
	return not _is_past(_moved_at.get(_sim.agents.serials[index], -100000), seconds)


## Writes a move down that something else has made, such as a fall out of a
## store. Everything that follows a move then happens for it as well.
func note_move(index: int, from: Vector3) -> void:
	_relocated_at[_sim.agents.serials[index]] = _tick
	_note(index, from, _sim.agents.positions[index], true)
	if loses_them:
		_sim.lost.lose(index, _LOST_TIME)


# --- Corruption -------------------------------------------------------------

func corrupt(index: int, seconds: float, share: float) -> void:
	_status.apply(index, Status.Kind.CORRUPTED, seconds, share)


func corrupt_boss(enemy: BigEnemy, seconds: float, share: float) -> void:
	enemy.status.put(Status.Kind.CORRUPTED, seconds, share)


func is_corrupted(index: int) -> bool:
	return _sim.agents.status_flags[index] & _CORRUPTED != 0


## What a Corrupted enemy takes on top of the damage of every hit.
func get_share(index: int) -> float:
	var power: float = _sim.agents.status_powers[index * Status.COUNT + Status.Kind.CORRUPTED]
	return _add_up(power, _sim.agents.serials[index])


## Something heavy that cannot be moved takes a further 10% for 4 seconds.
func burden(index: int) -> void:
	_burden_ends[_sim.agents.serials[index]] = _tick + _ticks(BURDEN_TIME)
	corrupt(index, BURDEN_TIME, 0.0)


func burden_boss(enemy: BigEnemy) -> void:
	_burden_ends[-enemy.get_instance_id()] = _tick + _ticks(BURDEN_TIME)
	corrupt_boss(enemy, BURDEN_TIME, 0.0)


## Burdens every heavy enemy and boss in a circle.
func burden_tough(center: Vector3, radius: float) -> void:
	for index in _sim.query_circle(center, radius):
		if _sim.is_agent_heavy(index):
			burden(index)
	for enemy in Hits.get_big_enemies(_sim):
		if enemy.get_flat_distance_to(center) <= radius + enemy.radius:
			burden_boss(enemy)


## Its Corruption counts twice for a moment. Rift Prison calls this on every
## tick. `key` is a serial, or a boss's instance id made negative.
func double_share(key: int) -> void:
	_double_ends[key] = _tick + 3


# --- Inside -----------------------------------------------------------------

## HordeStatus reports every hit on the swarm here.
func report_hit(index: int, hit: HitInfo) -> void:
	for listener in hit_listeners:
		listener.call(index, hit)


## Called once per tick by HordeStatus, before anybody moves.
func step() -> void:
	_tick += 1
	_marks = 0
	for enemy in Hits.get_big_enemies(_sim):
		var power: float = enemy.status.get_power(Status.Kind.CORRUPTED)
		enemy.status.corrupt_extra = _add_up(power, -enemy.get_instance_id()) - power
	if not _moves.is_empty():
		var moves: Array[RiftMove] = _moves
		_moves = []
		if carries_states:
			_carried.pass_on(moves)
		moved.emit(moves)
	if _tick % _PRUNE_TICKS == 0:
		_carried.forget_old()
		for book: Dictionary in [_relocated_at, _moved_at]:
			for serial: int in book.keys():
				if _is_past(book[serial], 10.0):
					book.erase(serial)
		for book: Dictionary in [_burden_ends, _double_ends]:
			for key: int in book.keys():
				if int(book[key]) < _tick:
					book.erase(key)


## Called once per tick by HordeSim, after everybody has moved. A pile and a
## folding floor win against the push of the crowd.
func settle(delta: float) -> void:
	for settler in settlers:
		settler.call(delta)
	if _folds.is_empty():
		return
	var agents: HordeAgents = _sim.agents
	for serial: int in _folds.keys():
		var entry: Fold = _folds[serial]
		var index: int = agents.find(serial)
		if index == -1 or agents.body_flags[index] & HordeSteering.IN_AIR:
			_folds.erase(serial)
			continue
		entry.age += delta
		if entry.age >= FOLD_TIME + entry.hold:
			_folds.erase(serial)
		var share: float = clampf(entry.age / FOLD_TIME, 0.0, 1.0)
		var place: Vector3 = entry.from.lerp(entry.to, share * share)
		place.y = _sim.nav.height_at(place)
		_put(index, place, entry.last)
		entry.last = place
		agents.attack_cooldowns[index] = maxf(agents.attack_cooldowns[index], 0.1)


func _put(index: int, place: Vector3, previous: Vector3) -> void:
	var agents: HordeAgents = _sim.agents
	agents.positions[index] = place
	agents.previous_positions[index] = previous
	agents.knock_x[index] = 0.0
	agents.knock_z[index] = 0.0
	# It must not follow the way it was going to walk where it stood before.
	var way: Vector3 = _sim.get_flow_direction(place)
	agents.flow_x[index] = way.x
	agents.flow_z[index] = way.z
	agents.cells[index] = maxi(_sim.nav.cell_at(place), 0)


func _note(index: int, from: Vector3, to: Vector3, is_relocated: bool) -> void:
	var entry: RiftMove = RiftMove.new()
	entry.serial = _sim.agents.serials[index]
	entry.from = from
	entry.to = to
	entry.is_relocated = is_relocated
	_moves.append(entry)
	_moved_at[entry.serial] = _tick


func _add_up(power: float, key: int) -> float:
	if not _double_ends.is_empty() and int(_double_ends.get(key, -1)) >= _tick:
		power *= 2.0
	power += _status.rules.corrupt_bonus
	if not _burden_ends.is_empty() and int(_burden_ends.get(key, -1)) >= _tick:
		power += BURDEN
	return minf(power, MOST_EXTRA)


func _is_past(tick: int, seconds: float) -> bool:
	return _tick - tick >= _ticks(seconds)


func _ticks(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)
