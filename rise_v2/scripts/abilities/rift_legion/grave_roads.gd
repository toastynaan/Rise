class_name GraveRoads
extends ArmyOrder
## Every open grave leads to every other. A summon with nobody to fight
## walks to the nearest grave, drops in and climbs out of the one closest to
## the thickest group. A warrior that holds an enemy beside a grave falls in
## with it, and both come up at the far end of the room, the enemy on its
## back. Whoever stands where a summon climbs out is knocked over.
##
## Graves are not used up. A summon travels once every three seconds. Heavy
## enemies are never taken along. Made by RiftLegionRule.

const AGAIN: float = 3.0
const _THINK_TICKS: int = 10
const _LEASH: float = 21.0
const _CROWD_REACH: float = 5.0
const _LEAST_CROWD: int = 2
const _FIGHT_REACH: float = 4.5
const _WALK: float = 12.0
const _LEAST_WAY: float = 5.0
const _ENTER: float = 0.9
## A warrior falls into a grave this close with whom it holds.
const _FALL_REACH: float = 2.6
const _MOST_PAIRS: int = 6
const _DEPTH: float = 2.2
const _STAY: float = 4.0
const _TOPPLE_REACH: float = 1.7
const _MOST_TOPPLED: int = 4
const _DOWN_TIME: float = 1.6
## Longer than a summon needs to sink and rise.
const _LOST_AFTER: float = 2.0


## An enemy that a summon takes along.
class Catch:
	var serial: int
	var to: Vector3
	var time_left: float = Summon.SINK_TIME


## Counted for tests.
var travel_count: int = 0
var catch_count: int = 0

var _tick: int = 0
## The grave each summon walks to, and the one it comes out of.
var _ways: Dictionary = {}
## Seconds until each may travel again.
var _rest: Dictionary = {}
## Summons on their way up.
var _climbing: Dictionary = {}
var _catches: Array[Catch] = []


func is_active() -> bool:
	return not _ways.is_empty()


func get_place(summon: Summon) -> Vector3:
	return (_ways[summon][0] as Grave).position if _ways.has(summon) else Vector3.INF


func step(delta: float) -> void:
	_tick += 1
	for summon: Summon in _rest.keys():
		_rest[summon] -= delta
		if _rest[summon] <= 0.0:
			_rest.erase(summon)
	_step_catches(delta)
	_step_climbing(delta)
	if _tick % _THINK_TICKS == 0:
		_think()
	for summon: Summon in _ways.keys():
		var entry: Grave = _ways[summon][0]
		var exit: Grave = _ways[summon][1]
		if not _is_free(summon) or not entry.is_open() or not exit.is_open():
			_ways.erase(summon)
		elif RiftSpots.flat_distance(summon.position, entry.position) <= _ENTER:
			_ways.erase(summon)
			travel(summon, entry.position, exit.position)


## Sends one summon down here and up there.
func travel(summon: Summon, from: Vector3, to: Vector3) -> void:
	var spot: Vector3 = RiftSpots.find_open(army.horde, to, 2.0)
	if not spot.is_finite():
		return
	travel_count += 1
	summon.sink(spot)
	summon.stay_left = 0.0
	_rest[summon] = AGAIN
	_climbing[summon] = _LOST_AFTER
	RiftHoles.open(army, from, 0.8 * summon.size, 0.3)
	RiftHoles.open(army, spot, 0.8 * summon.size, 0.7)
	army.bones.dirt(from, 5, 3.0, 0.5)
	Sfx.play(&"dash", -12.0)


## Whoever is on the way down stands beside the first grave again.
func let_all_go() -> void:
	for caught in _catches:
		var index: int = army.horde.agents.find(caught.serial)
		if index != -1:
			army.horde.bodies.set_on_floor(index)
	_catches.clear()
	_ways.clear()


func _is_free(summon: Summon) -> bool:
	return summon.is_up() and not summon.is_led and not _rest.has(summon) and not summon.march_to.is_finite()


func _think() -> void:
	_ways.clear()
	if army.command.is_active() or army.graves.count() < 2:
		return
	var player: Vector3 = army.player.global_position
	var open: Array[Grave] = army.graves.find_near(player, _LEASH)
	if open.size() < 2:
		return
	var best: Grave = _find_exit(open)
	var pairs: int = 0
	var stays: bool = army.has_rule(&"arrows_from_below")
	for summon in army.summons:
		if not _is_free(summon):
			continue
		# These shoot through the graves instead. See ArrowsFromBelow.
		if stays and summon.unit == ArmySim.Unit.ARCHER:
			continue
		var entry: Grave = army.graves.find_nearest(summon.position, _WALK)
		if entry == null:
			continue
		if not summon.grips.is_empty():
			if summon.unit == ArmySim.Unit.WARRIOR and pairs < _MOST_PAIRS:
				pairs += int(_fall_in(summon, entry, open))
		elif best != null and summon.stay_left <= 0.0 and entry.position.distance_to(best.position) >= _LEAST_WAY:
			if army.horde.query_circle(summon.position, _FIGHT_REACH).is_empty() and army.horde.nav.has_clear_line(summon.position, entry.position):
				_ways[summon] = [entry, best]


## The grave with the most enemies around it.
func _find_exit(open: Array[Grave]) -> Grave:
	var best: Grave = null
	var most: int = _LEAST_CROWD - 1
	for grave in open:
		var count: int = army.horde.query_circle(grave.position, _CROWD_REACH).size()
		if count > most:
			most = count
			best = grave
	return best


## Backward into the grave, with whom it holds. They come up as far from the
## player as the graves lead.
func _fall_in(summon: Summon, entry: Grave, open: Array[Grave]) -> bool:
	if summon.position.distance_to(entry.position) > _FALL_REACH:
		return false
	var player: Vector3 = army.player.global_position
	var exit: Grave = open.back()
	if exit.position.distance_to(entry.position) < _LEAST_WAY or exit.position.distance_to(player) < entry.position.distance_to(player) + 1.0:
		return false
	var agents: HordeAgents = army.horde.agents
	var caught: bool = false
	for index in summon.body.touching:
		if index >= agents.count or agents.body_flags[index] & HordeBodies.Flag.HELD == 0 or not army.horde.status.rift.can_relocate(index):
			continue
		var entry_catch: Catch = Catch.new()
		entry_catch.serial = agents.serials[index]
		entry_catch.to = exit.position
		_catches.append(entry_catch)
		army.horde.bodies.set_on_floor(index)
		army.horde.bodies.hang(index, -_DEPTH, Summon.SINK_TIME + 0.2)
		catch_count += 1
		caught = true
	if caught:
		summon.grips.clear()
		travel(summon, entry.position, exit.position)
	return caught


func _step_catches(delta: float) -> void:
	for n in range(_catches.size() - 1, -1, -1):
		_catches[n].time_left -= delta
		if _catches[n].time_left <= 0.0:
			_put_out(_catches[n])
			_catches.remove_at(n)


func _put_out(caught: Catch) -> void:
	var index: int = army.horde.agents.find(caught.serial)
	if index == -1:
		return
	army.horde.bodies.set_on_floor(index)
	if army.horde.status.rift.relocate(index, caught.to):
		army.horde.agents.down_guards[index] = 0.0
		army.horde.bodies.put_down(index, _DOWN_TIME)


func _step_climbing(delta: float) -> void:
	for summon: Summon in _climbing.keys():
		_climbing[summon] -= delta
		if summon.is_up():
			_climbing.erase(summon)
			_arrive(summon)
		elif _climbing[summon] <= 0.0 or not summon.is_alive():
			_climbing.erase(summon)


func _arrive(summon: Summon) -> void:
	summon.stay_left = _STAY
	var toppled: int = 0
	for index in army.horde.query_circle(summon.position, _TOPPLE_REACH):
		if toppled >= _MOST_TOPPLED:
			return
		if not army.horde.is_agent_heavy(index) and army.horde.bodies.put_down(index):
			toppled += 1
