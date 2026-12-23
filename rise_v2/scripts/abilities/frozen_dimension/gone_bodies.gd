class_name GoneBodies
extends RefCounted
## Normal enemies that have been knocked out of the world and fall back into
## it. At most 25 are gone at once, and one enemy goes once every 8 seconds.
## Owned by FrozenDimensionRule.
##
##   gone.take(index)                  back in 3 seconds, where it stood
##   gone.take(index, 1.5, foe)        falls on that enemy
##   gone.sink_later(index, 1.5, foe)  first sinks through the floor
##   gone.freeze_when_down(serial, 2)  Freezes one that is in the air now

const MOST: int = 25
const AGAIN_AFTER: float = 8.0
const GONE_TIME: float = 3.0
const FALL_HEIGHT: float = 7.0
const REACH: float = 1.5
## How long the freeze lasts once it has landed.
const KEPT_FREEZE: float = 1.0
const SINK_TIME: float = 0.45
const _TARGET_RANGE: float = 10.0
const _DEPTH: float = 1.9
const _FALL_SPEED: float = -7.0
const _RETRY: float = 0.25
const _LONGEST_FALL: int = 240


## One enemy that is out of the world.
class Gone:
	var store: RiftStore
	var place: Vector3
	var wait: float
	## Whom it falls on, or null.
	var target: Foe


## One enemy that sinks into the floor.
class Sinking:
	var serial: int
	var age: float = 0.0
	var wait: float
	var target: Foe


## What a landing does, with the player's bonuses.
var damage: float = 24.0
var all: Array[Gone] = []
## How many have gone and come back since the start.
var taken_count: int = 0
var landed_count: int = 0

var _horde: HordeSim
var _sinking: Array[Sinking] = []
## Serial to [seconds of freeze, tick it began to fall].
var _falling: Dictionary = {}
## The tick until which each enemy cannot be taken again, by serial.
var _spared_until: Dictionary = {}


func _init(horde: HordeSim) -> void:
	_horde = horde


func count() -> int:
	return all.size() + _sinking.size()


func can_take(index: int) -> bool:
	if count() >= MOST or not _horde.status.rift.can_fold(index):
		return false
	return Engine.get_physics_frames() >= int(_spared_until.get(_horde.agents.serials[index], 0))


## Knocks it out of the world. False if it cannot go now.
func take(index: int, seconds: float = GONE_TIME, target: Foe = null) -> bool:
	return can_take(index) and _take(index, seconds, target)


## Lets it sink through the floor first.
func sink_later(index: int, seconds: float, target: Foe) -> bool:
	if not can_take(index):
		return false
	var entry: Sinking = Sinking.new()
	entry.serial = _horde.agents.serials[index]
	entry.wait = seconds
	entry.target = target
	_sinking.append(entry)
	_spare(entry.serial)
	VoidFx.ring(_horde, _horde.agents.positions[index], 0.9)
	return true


func freeze_when_down(serial: int, seconds: float) -> void:
	_falling[serial] = [seconds, Engine.get_physics_frames()]


func step(delta: float) -> void:
	for n in range(all.size() - 1, -1, -1):
		var entry: Gone = all[n]
		entry.wait -= delta
		if entry.wait <= 0.0:
			if _drop(entry):
				all.remove_at(n)
			else:
				entry.wait = _RETRY
	_watch_falling()
	if _spared_until.size() > 300:
		_forget_old()


## Called at the end of every tick of the swarm: who sinks is held deeper and
## deeper in the floor.
func sink(delta: float) -> void:
	var agents: HordeAgents = _horde.agents
	for n in range(_sinking.size() - 1, -1, -1):
		var entry: Sinking = _sinking[n]
		var index: int = agents.find(entry.serial)
		if index == -1 or not _horde.status.rift.can_fold(index):
			_sinking.remove_at(n)
			continue
		entry.age += delta
		var ground: float = _horde.nav.height_at(agents.positions[index])
		if entry.age >= SINK_TIME:
			_sinking.remove_at(n)
			agents.positions[index].y = ground
			_take(index, entry.wait, entry.target)
			continue
		agents.knock_x[index] = 0.0
		agents.knock_z[index] = 0.0
		agents.positions[index].y = ground - _DEPTH * entry.age / SINK_TIME


## Everybody is back at once, on the floor. For when the rule ends.
func let_out() -> void:
	for entry in all:
		entry.store.let_out(entry.place)
	all.clear()
	_sinking.clear()
	_falling.clear()


## Where the next body of this entry comes down.
func find_landing(entry: Gone) -> Vector3:
	return entry.target.get_position() if entry.target != null else entry.place


func _take(index: int, seconds: float, target: Foe) -> bool:
	var entry: Gone = Gone.new()
	entry.place = _horde.agents.positions[index]
	entry.wait = seconds
	entry.target = target
	entry.store = RiftStore.new(_horde)
	if not entry.store.take(index):
		return false
	all.append(entry)
	taken_count += 1
	VoidFx.mark(_horde, entry.place)
	IceShatter.throw(_horde, entry.place + Vector3.UP, 2, Vector3.UP * 2.0)
	FrostFx.chips(_horde, entry.place + Vector3.UP)
	return true


## It is back in the air, over its spot or over something Brittle.
func _drop(entry: Gone) -> bool:
	var target: Foe = entry.target if entry.target != null else _find_brittle(entry.place)
	var goal: Vector3 = target.get_position() if target != null else entry.place
	var serials: Array[int] = entry.store.spill(goal, 1)
	if serials.is_empty():
		return entry.store.get_count() == 0
	var agents: HordeAgents = _horde.agents
	var index: int = agents.find(serials[0])
	if index == -1:
		return true
	_horde.bodies.toss(index, Vector3.ZERO, damage, FrozenDimensionRule.SOURCE)
	agents.impact_radii[index] = REACH
	agents.fall_speeds[index] = _FALL_SPEED
	# A statue falls stiffly.
	agents.spins[index] = 0.0
	agents.tilts[index] = 0.0
	agents.positions[index].y += FALL_HEIGHT
	agents.previous_positions[index] = agents.positions[index]
	_horde.status.ice.freeze(index, KEPT_FREEZE, true)
	_spare(serials[0])
	_falling[serials[0]] = [KEPT_FREEZE, Engine.get_physics_frames()]
	return true


## Whoever has landed stands there as a statue.
func _watch_falling() -> void:
	if _falling.is_empty():
		return
	var agents: HordeAgents = _horde.agents
	for serial: int in _falling.keys():
		var index: int = agents.find(serial)
		var entry: Array = _falling[serial]
		if index != -1 and agents.body_flags[index] & HordeSteering.IN_AIR and Engine.get_physics_frames() - int(entry[1]) < _LONGEST_FALL:
			var time: int = index * Status.COUNT + Status.Kind.FROZEN
			if agents.status_times[time] > 0.0:
				agents.status_times[time] = maxf(agents.status_times[time], 0.5)
			continue
		_falling.erase(serial)
		landed_count += 1
		if index == -1:
			continue
		var place: Vector3 = agents.positions[index]
		_horde.bodies.set_on_floor(index)
		agents.down_times[index] = 0.0
		agents.knock_x[index] = 0.0
		agents.knock_z[index] = 0.0
		# It is Frozen already. The time counts from the landing.
		_horde.status.ice.thaw(index)
		agents.thaw_ticks[index] = 0
		_horde.status.ice.freeze(index, entry[0], true)
		FrostFx.ring(_horde, place, REACH)
		FrostFx.chips(_horde, place + Vector3.UP * 0.4)


## The nearest Brittle enemy in reach, bosses included.
func _find_brittle(place: Vector3) -> Foe:
	var ice: IceRules = _horde.status.ice
	if not ice.has_brittle():
		return null
	var best: Foe = null
	var nearest: float = _TARGET_RANGE
	for enemy in Hits.get_big_enemies(_horde):
		var distance: float = enemy.get_flat_distance_to(place)
		if ice.get_boss_ice(enemy) != null and distance < nearest:
			nearest = distance
			best = Foe.from_boss(enemy)
	for index in _horde.query_circle(place, _TARGET_RANGE):
		var distance: float = RiftSpots.flat_distance(_horde.agents.positions[index], place)
		if distance < nearest and ice.is_brittle(index):
			nearest = distance
			best = Foe.from_swarm(_horde, index)
	return best


func _spare(serial: int) -> void:
	_spared_until[serial] = Engine.get_physics_frames() + roundi(AGAIN_AFTER * Engine.physics_ticks_per_second)


func _forget_old() -> void:
	var now: int = Engine.get_physics_frames()
	for serial: int in _spared_until.keys():
		if int(_spared_until[serial]) < now:
			_spared_until.erase(serial)
