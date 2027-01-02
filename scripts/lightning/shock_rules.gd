class_name ShockRules
extends RefCounted
## Everything about Shocked and numb enemies. Owned by HordeStatus
## (`horde.status.shock`).
##
##   var shock: ShockRules = ShockRules.find(self)
##   shock.is_shocked(index)              shock.is_boss_shocked(enemy)
##   shock.find_shocked_near(place, 6.0)  indices, good for this tick
##   shock.find_shocked_bosses(place, 6.0)
##   shock.shock(index, 4.0, 5.0)         seconds, arc damage
##   shock.discharge(index)               true if it was Shocked. No hit needed
##   shock.discharge_boss(enemy)
##   shock.discharge_near(place, 6.0)     how many it set off
##   shock.is_numb(index)                 shock.make_numb(index)
##   shock.soak(index, 4.0)               arcs jump twice as far from it
##
## With a Foe, which is either kind of enemy: shock_foe(), is_foe_shocked(),
## discharge_foe().
##
## The rules:
##   Lightning holds whoever it strikes for a moment and burns them. See
##   Electrocution.
##   Arcs are closed at first: then nothing jumps from one enemy to another. A
##   Lightning class, a Fusion with Lightning, Conductor or Last Spark opens
##   them (`arcs.is_open`). See LightningRules.
##   With open arcs, any hit that is not a side effect discharges a Shocked
##   enemy. An arc leaves it, and what the arc hits is Shocked. See ShockArcs.
##   A discharged enemy goes numb for a moment: its touch does no harm and
##   the player runs through it. Not again for a while. A heavy one still
##   blocks and hurts half as much. A boss never goes numb.
##
## LightningRules, on the player, sets the numbers of passives and class
## steps in `arcs` and here. What it looks like is in ShockView.

## Lightning of the player struck an enemy here. Not sent for side effects.
## Do not hit anybody from a handler: note it, and act in the next tick.
signal struck(place: Vector3, hit: HitInfo)
## A bolt from the sky hit this place.
signal landed(place: Vector3)

const NUMB_TIME: float = 0.8
## Seconds from the end of being numb until it can happen again.
const NUMB_GUARD: float = 2.2
const HEAVY_NUMB_HARM: float = 0.5
const _SHOCKED: int = 1 << Status.Kind.SHOCKED
const _CHAR_COLOR: Color = Color(0.045, 0.04, 0.045)
const _CHAR_SHARE: float = 0.82
## A body with a hole in it is burnt around the hole, not all over.
const _BORED_CHAR_SHARE: float = 0.2

## Made anew every tick. An enemy may have died since: check its health.
var shocked: PackedInt32Array = PackedInt32Array()
var arcs: ShockArcs
## Whom a current holds and burns.
var currents: Electrocution
## Storm Edge, or null. It sends a cut along with its arc.
var edge: StormEdgeRule
## Last Spark: the dying throw their charge at the toughest enemy near.
var throws_sparks: bool = false

var _sim: HordeSim
var _status: HordeStatus
var _view: ShockView
var _jolts: BodyJolts
## The tick until which each enemy is wet, by serial.
var _wet: Dictionary = {}
## Charges set off in this tick, by serial. An enemy killed by the hit that
## set it off still counts as Shocked. See on_death().
var _just_spent: Dictionary = {}


static func find(node: Node) -> ShockRules:
	var horde: HordeSim = HordeSim.find(node)
	if horde == null or horde.status == null:
		return null
	return horde.status.shock


func _init(sim: HordeSim, status: HordeStatus) -> void:
	_sim = sim
	_status = status
	arcs = ShockArcs.new(sim, self)
	currents = Electrocution.new(sim, self)
	_jolts = BodyJolts.new(sim)


func is_shocked(index: int) -> bool:
	return _sim.agents.status_flags[index] & _SHOCKED != 0


func is_boss_shocked(enemy: BigEnemy) -> bool:
	return enemy.status.has(Status.Kind.SHOCKED)


func is_foe_shocked(foe: Foe) -> bool:
	var index: int = foe.get_index()
	if index != -1:
		return is_shocked(index)
	return foe.is_alive() and is_boss_shocked(foe.get_boss())


func find_shocked_near(place: Vector3, radius: float) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for index in _sim.query_circle(place, radius):
		if is_shocked(index):
			result.append(index)
	return result


func find_shocked_bosses(place: Vector3, radius: float) -> Array[BigEnemy]:
	var result: Array[BigEnemy] = []
	for enemy in Hits.get_big_enemies(_sim):
		if is_boss_shocked(enemy) and enemy.get_flat_distance_to(place) <= radius + enemy.radius:
			result.append(enemy)
	return result


## Leaves an enemy Shocked without hitting it. `power` is the damage of the
## arc it will give.
func shock(index: int, seconds: float, power: float) -> void:
	if _sim.agents.healths[index] > 0.0:
		_status.put(index, Status.Kind.SHOCKED, seconds, power)


func shock_foe(foe: Foe, seconds: float, power: float) -> void:
	var index: int = foe.get_index()
	if index != -1:
		shock(index, seconds, power)
	elif foe.is_alive():
		foe.get_boss().status.put(Status.Kind.SHOCKED, seconds, power)


## Sets off the charge of a Shocked enemy: an arc leaves it and it goes
## numb. False if it had none. `by` is the hit that did it, if there was one.
func discharge(index: int, by: HitInfo = null) -> bool:
	if not is_shocked(index):
		return false
	var agents: HordeAgents = _sim.agents
	var power: float = agents.status_powers[index * Status.COUNT + Status.Kind.SHOCKED]
	arcs.book(Foe.from_swarm(_sim, index), power, null, by)
	_just_spent[agents.serials[index]] = power
	_status.clear(index, Status.Kind.SHOCKED)
	make_numb(index)
	return true


func discharge_boss(enemy: BigEnemy, by: HitInfo = null) -> bool:
	if not is_boss_shocked(enemy):
		return false
	arcs.book(Foe.from_boss(enemy), enemy.status.get_power(Status.Kind.SHOCKED), null, by)
	enemy.status.clear(Status.Kind.SHOCKED)
	return true


func discharge_foe(foe: Foe) -> bool:
	var index: int = foe.get_index()
	if index != -1:
		return discharge(index)
	return foe.is_alive() and discharge_boss(foe.get_boss())


## Sets off every charge in a circle. Returns how many there were.
func discharge_near(place: Vector3, radius: float) -> int:
	var count: int = 0
	for index in find_shocked_near(place, radius):
		count += int(discharge(index))
	for enemy in find_shocked_bosses(place, radius):
		count += int(discharge_boss(enemy))
	return count


func is_numb(index: int) -> bool:
	return Engine.get_physics_frames() < _sim.agents.numb_ends[index]


## True if the player can run straight through it: numb, and not heavy.
func is_open(index: int) -> bool:
	return is_numb(index) and _sim.agents.numb_harms[index] <= 0.0


## False if it was numb too recently. `ignores_guard` numbs it anyway.
func make_numb(index: int, ignores_guard: bool = false) -> bool:
	var now: int = Engine.get_physics_frames()
	if now < _sim.agents.numb_guards[index] and not ignores_guard:
		return false
	var ticks: int = ceili(NUMB_TIME * Engine.physics_ticks_per_second)
	let_through(index, ticks)
	_sim.agents.numb_guards[index] = now + ticks + ceili(NUMB_GUARD * Engine.physics_ticks_per_second)
	jolt(index, ticks)
	return true


## Numb for a few ticks, without using up its turn. Become the Storm.
func let_through(index: int, ticks: int) -> void:
	var agents: HordeAgents = _sim.agents
	agents.numb_ends[index] = maxi(agents.numb_ends[index], Engine.get_physics_frames() + ticks)
	agents.numb_harms[index] = HEAVY_NUMB_HARM if _sim.is_agent_heavy(index) else 0.0


## Makes the enemy wet: arcs jump twice as far from it.
func soak(index: int, seconds: float) -> void:
	_wet[_sim.agents.serials[index]] = Engine.get_physics_frames() + ceili(seconds * Engine.physics_ticks_per_second)


func is_wet(serial: int) -> bool:
	return int(_wet.get(serial, 0)) > Engine.get_physics_frames()


## The current goes through a body: it jerks and its limbs fly about.
func jolt(index: int, ticks: int = BodyJolts.SHORT) -> void:
	_jolts.add(index, ticks)


## Called by HordeStatus when an enemy dies, before it leaves the arrays.
func on_death(index: int, death: DeathInfo) -> void:
	var serial: int = _sim.agents.serials[index]
	var power: float = _just_spent.get(serial, 0.0)
	if is_shocked(index):
		power = _sim.agents.status_powers[index * Status.COUNT + Status.Kind.SHOCKED]
	if throws_sparks and power > 0.0:
		arcs.book_spark(death.position, power)
	if death.school == Schools.School.LIGHTNING and not death.iced:
		death.tint = death.tint.lerp(_CHAR_COLOR, _CHAR_SHARE if death.bore == Vector3.ZERO else _BORED_CHAR_SHARE)
		CharredBodies.of(_sim).add(death.position, death.body_scale)


func step() -> void:
	_just_spent.clear()
	_sort_enemies()
	currents.step()
	_jolts.step()
	arcs.step()
	if Engine.get_physics_frames() % 60 == 0:
		_drop_dry()
	if _view == null and not shocked.is_empty():
		_view = ShockView.new()
		_view.horde = _sim
		Level.of(_sim).add_child(_view)


func _sort_enemies() -> void:
	var flags: PackedInt32Array = _sim.agents.status_flags
	shocked.clear()
	for i in _sim.agents.count:
		if flags[i] & _SHOCKED:
			shocked.append(i)


func _drop_dry() -> void:
	for serial: int in _wet.keys():
		if not is_wet(serial):
			_wet.erase(serial)
