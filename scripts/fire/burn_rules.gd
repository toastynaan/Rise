class_name BurnRules
extends RefCounted
## Everything about burning enemies beyond the damage of the fire itself.
## Owned by HordeStatus (`horde.status.burn`).
##
## Ask it which enemies burn:
##
##   var burn: BurnRules = BurnRules.find(self)
##   burn.count()                      how many swarm enemies burn
##   burn.find_near(place, 6.0)        their indices, good for this tick
##   burn.is_burning(index)
##   burn.get_seconds(index)           how long it has burned so far
##   burn.ignite(index, 3.0, 5.0)      lights one: seconds, damage a second
##   burn.put_out(index)
##   BurnRules.get_burning_bosses(self)
##
## It also runs the rules that passives and class steps switch on. FireRules,
## on the player, sets those:
##   flash_after   an enemy bursts each time it has burned this long
##   combustion    a fire hit from another ability than the one that lit
##                 the enemy makes it burst
##   quickens      a second state makes fire burn twice as fast
##   is_undying    fire does not go out until its victim dies
##
## Bodies on fire weave as they run and turn to coal. BurningView draws
## the flames.

## What damage to an enemy with melted armor is multiplied by.
const MELTED_DAMAGE: float = 1.2
const _BURNING: int = 1 << Status.Kind.BURNING
const _CHAR_COLOR: Color = Color(0.045, 0.036, 0.032)
const _CHAR_SHARE: float = 0.85
const _BURST_RADIUS: float = 1.8
const _BURST_FORCE: float = 5.0
const _BURST_BURN_TIME: float = 2.5
## A burst passes fire on at this share of its strength.
const _BURST_KEEP: float = 0.6
const _MAX_BURSTS_PER_TICK: int = 6
const _MAX_WAITING: int = 36
const _MERGE_RANGE: float = 1.0
## How hard a burning body weaves, and how often it is steered.
const _WEAVE: float = 0.4
const _WEAVE_TICKS: int = 4

## The swarm enemies that burn, by index. Made anew every tick. One of them
## may have died since: check its health.
var burning: PackedInt32Array = PackedInt32Array()

## The ids of abilities that deal all their damage by burning. What burns of
## theirs counts as theirs in the DamageLog, not as "Burning".
var credited: Dictionary = {}

var flash_after: float = 0.0
## Damage of the two kinds of burst. 0 turns Combustion off.
var flash_damage: float = 0.0
var combustion_damage: float = 0.0
var quickens: bool = false
var quick_speed: float = 2.0
var is_undying: bool = false
## Above 0 for a moment when every fire flares up. For the look only.
var flare: float = 0.0
## The rule that runs fire along spilled blood. Null without the Hellfire
## Fusion.
var hellfire: HellfireRule

var _sim: HordeSim
var _status: HordeStatus
var _view: BurningView
var _tick: int = 0
## Seconds left of melted armor, by serial.
var _melted: Dictionary = {}
## Bursts waiting for their turn: [position, damage, burn, source].
var _bursts: Array[Array] = []


static func find(node: Node) -> BurnRules:
	var horde: HordeSim = HordeSim.find(node)
	if horde == null or horde.status == null:
		return null
	return horde.status.burn


static func get_burning_bosses(node: Node) -> Array[BigEnemy]:
	var result: Array[BigEnemy] = []
	for enemy in Hits.get_big_enemies(node):
		if enemy.status.has(Status.Kind.BURNING):
			result.append(enemy)
	return result


func _init(sim: HordeSim, status: HordeStatus) -> void:
	_sim = sim
	_status = status


func count() -> int:
	return burning.size()


func is_burning(index: int) -> bool:
	return _sim.agents.status_flags[index] & _BURNING != 0


func get_seconds(index: int) -> float:
	return _sim.agents.burn_ages[index] if is_burning(index) else 0.0


func find_near(place: Vector3, radius: float) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for index in _sim.query_circle(place, radius):
		if is_burning(index):
			result.append(index)
	return result


## `source` is the id of the ability that lights it. See Combustion.
func ignite(index: int, seconds: float, power: float, source: StringName = &"") -> void:
	if not is_burning(index):
		_sim.agents.burn_sources[index] = source
	_status.apply(index, Status.Kind.BURNING, seconds, power)


## Whom the burn damage of an enemy counts for in the DamageLog.
func get_credit(index: int) -> StringName:
	var source: StringName = _sim.agents.burn_sources[index]
	return source if credited.has(source) else &"burning"


func put_out(index: int) -> void:
	_status.clear(index, Status.Kind.BURNING)


## Melts the armor of a heavy enemy: it takes more damage from everything.
func melt(index: int, seconds: float) -> void:
	_melted[_sim.agents.serials[index]] = seconds


func is_melted(index: int) -> bool:
	return not _melted.is_empty() and _melted.has(_sim.agents.serials[index])


func get_damage_scale(index: int) -> float:
	return MELTED_DAMAGE if is_melted(index) else 1.0


## How many times as fast an enemy with these states burns.
func get_burn_speed(flags: int) -> float:
	return quick_speed if quickens and flags & ~_BURNING != 0 else 1.0


## Books a burst of flame at `place`. Bursts close together count as one.
func book_burst(place: Vector3, damage: float, burn_power: float, source: StringName) -> void:
	for waiting in _bursts:
		if (waiting[0] as Vector3).distance_to(place) < _MERGE_RANGE:
			waiting[1] = maxf(waiting[1], damage)
			return
	if _bursts.size() < _MAX_WAITING:
		_bursts.append([place, damage, burn_power, source])


## Called for every hit of the Fire school, before its burn is applied.
func on_fire_hit(index: int, hit: HitInfo, was_burning: bool) -> void:
	var agents: HordeAgents = _sim.agents
	if not was_burning:
		agents.burn_sources[index] = hit.source
	elif combustion_damage > 0.0 and not hit.is_secondary and agents.burn_sources[index] != hit.source:
		# The fire now belongs to this ability, so it takes another one
		# to set the enemy off again.
		agents.burn_sources[index] = hit.source
		book_burst(agents.positions[index], combustion_damage, agents.status_powers[index * Status.COUNT + Status.Kind.BURNING], &"combustion")


## A body that dies on fire is coal, and throws up embers.
func on_death(position: Vector3, death: DeathInfo) -> void:
	death.tint = death.tint.lerp(_CHAR_COLOR, _CHAR_SHARE)
	FireFx.embers(_sim, position + Vector3.UP * death.body_scale)


func step(delta: float) -> void:
	_tick += 1
	flare = maxf(flare - delta * 1.6, 0.0)
	_cool_melted(delta)
	_burn_on(delta)
	_run_bursts()
	if _view == null and not burning.is_empty():
		_view = BurningView.new()
		_view.horde = _sim
		Level.of(_sim).add_child(_view)


func _burn_on(delta: float) -> void:
	var agents: HordeAgents = _sim.agents
	var ages: PackedFloat32Array = agents.burn_ages
	for i in burning:
		var age: float = ages[i] + delta
		ages[i] = age
		if flash_after > 0.0 and fmod(age, flash_after) < delta and age >= flash_after:
			book_burst(agents.positions[i], flash_damage, agents.status_powers[i * Status.COUNT + Status.Kind.BURNING], &"flashpoint")
		if (i + _tick) % _WEAVE_TICKS == 0:
			_weave(agents, i, delta)


## A light enemy on fire runs from side to side with its limbs flying.
func _weave(agents: HordeAgents, index: int, delta: float) -> void:
	if agents.body_flags[index] & (HordeBodies.Flag.HELPLESS | HordeBodies.Flag.HELD | HordeBodies.Flag.FELLED) or agents.slows[index] <= 0.0:
		return
	agents.walk_phases[index] += delta * _WEAVE_TICKS * 7.0
	if _sim.is_agent_heavy(index):
		return
	var way: float = sin(_tick * 0.055 + agents.serials[index] * 1.7) * _WEAVE
	agents.knock_x[index] += cos(agents.yaws[index]) * way
	agents.knock_z[index] -= sin(agents.yaws[index]) * way


func _cool_melted(delta: float) -> void:
	for serial: int in _melted.keys():
		_melted[serial] -= delta
		if _melted[serial] <= 0.0:
			_melted.erase(serial)


func _run_bursts() -> void:
	for n in mini(_bursts.size(), _MAX_BURSTS_PER_TICK):
		var burst: Array = _bursts.pop_front()
		var hit: HitInfo = HitInfo.new()
		hit.damage = burst[1]
		hit.force = _BURST_FORCE
		hit.lift = 0.5
		hit.is_secondary = true
		hit.school = Schools.School.FIRE
		hit.source = burst[3]
		hit.status = Status.Kind.BURNING
		hit.status_time = _BURST_BURN_TIME
		hit.status_power = float(burst[2]) * _BURST_KEEP
		Hits.circle(_sim, burst[0], _BURST_RADIUS, hit)
		FireFx.burst(_sim, burst[0] + Vector3.UP * 0.6, _BURST_RADIUS)
