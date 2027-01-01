class_name Wounds
extends RefCounted
## Bleeding, the state of the Blood school. Hits open wounds, up to ten on
## one enemy, twenty on a boss. A full enemy bursts open for heavy damage.
##
## A hit opens wounds by itself: set HitInfo.wounds. Every hit of a Blood
## ability has one. Other systems call:
##
##   horde.wounds.open(index, 2, damage)     two wounds, as from such a hit
##   horde.wounds.get_count(index)
##   horde.wounds.burst(index)               bursts them now
##   horde.wounds.join(index, other)          each then has the wounds of both
##   horde.wounds.open_boss(enemy, ...) and burst_boss(enemy, ...)
##
## A burst deals again a share of the damage of every hit that opened one
## of its wounds. So stronger hits leave worse wounds.
##
## Owned by HordeSim. The count is in HordeAgents.wounds, and the damage
## the wounds hold in the enemy's power for Status.Kind.BLEEDING. A boss
## keeps both in its BossStatus. Bleeding enemies drip, and burst ones leave
## a pool: see SpilledBlood.

## An enemy or boss burst, with this many wounds.
signal enemy_burst(place: Vector3, count: int)

const SOURCE: StringName = &"wounds"
## The share of a hit's damage that its wound deals when it bursts.
const _DAMAGE_SHARE: float = 0.8
const _LEAST_DAMAGE: float = 2.0
## The most enemies that burst by themselves in one tick. The rest wait.
const _BURSTS_PER_TICK: int = 20
## The most bursts per tick that get a spray of their own.
const _SPRAYS_PER_TICK: int = 5
## Every enemy gets one chance to drip in this many ticks.
const _DRIP_TICKS: int = 24
const _DRIPS_PER_TICK: int = 5
## The same with Hellfire.
const _FREE_DRIP_TICKS: int = 11
const _FREE_DRIPS_PER_TICK: int = 9
const _BURST_FORCE: float = 5.0
const _BURST_POOL: float = 1.1
const _DEATH_POOL: float = 0.6
const _RIPE_REACH: float = 2.2
const _RIPE_TARGETS: int = 5

const _FLAG: int = 1 << Status.Kind.BLEEDING

var rules: WoundRules = WoundRules.new()
## The rule that yanks Bleeding enemies together. Null without the Bloodgrip
## Fusion.
var grip: BloodgripRule
## Red Ice: the blood of Chilled enemies freezes into spikes. Null without it.
var red_spikes: RedSpikes
## Open Vein: hits on a badly wounded enemy come out of another. Null
## without it.
var vein: OpenVeinRule

var _sim: HordeSim
var _gore: DeathDirector
## Serials of the enemies that are full, and will burst in the next tick.
var _due: Dictionary = {}
var _tick: int = 0
var _sprays: int = 0


func _init(sim: HordeSim) -> void:
	_sim = sim


## How many wounds an enemy counts as having.
func get_count(index: int) -> int:
	return mini(_sim.agents.wounds[index] * rules.weight, rules.limit)


func get_boss_count(enemy: BigEnemy) -> int:
	return mini(enemy.status.wounds * rules.weight, rules.boss_limit)


## Opens wounds on a living enemy. `damage` is that of the hit.
func open(index: int, amount: int, damage: float = 0.0) -> void:
	var agents: HordeAgents = _sim.agents
	if amount <= 0 or agents.healths[index] <= 0.0:
		return
	if rules.thins_blood and agents.status_flags[index] & ~_FLAG != 0:
		amount *= rules.thin_wounds
	var before: int = agents.wounds[index]
	var after: int = mini(before + amount, rules.limit)
	agents.wounds[index] = after
	agents.status_powers[_slot(index)] += _get_power(damage) * (after - before)
	agents.status_times[_slot(index)] = INF
	agents.status_flags[index] |= _FLAG
	_sim.status.refresh_slow(index)
	if after * rules.weight >= rules.limit:
		_due[agents.serials[index]] = true


## Bursts every wound of an enemy at once. `per_wound` is extra damage for
## each. `keep` is the share of the wounds that stay open. Returns how many
## wounds burst.
func burst(index: int, per_wound: float = 0.0, keep: float = 0.0, source: StringName = SOURCE) -> int:
	var agents: HordeAgents = _sim.agents
	var count: int = get_count(index)
	if count == 0 or agents.healths[index] <= 0.0:
		return 0
	var slot: int = _slot(index)
	var hit: HitInfo = _make_burst_hit(agents.status_powers[slot] * rules.weight + per_wound * count, source)
	if rules.is_ripe and count >= rules.limit and not _sim.is_agent_heavy(index):
		hit.damage = maxf(hit.damage, agents.healths[index] * 2.0 + 1.0)
	var left: int = floori(agents.wounds[index] * keep)
	agents.status_powers[slot] *= float(left) / agents.wounds[index]
	agents.wounds[index] = left
	if left == 0:
		_sim.status.remove(index, Status.Kind.BLEEDING)
	_due.erase(agents.serials[index])
	var place: Vector3 = agents.positions[index]
	var size: float = _sim.enemy_types[agents.type_ids[index]].body_scale
	_show_burst(place, size)
	_sim.damage_agent(index, hit, Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU))
	enemy_burst.emit(place, count)
	return count


## Opens wounds on up to `limit` enemies around a place. Returns how many
## were wounded.
func open_around(place: Vector3, radius: float, limit: int, amount: int, damage: float) -> int:
	var count: int = 0
	for index in _sim.query_circle(place, radius):
		if count >= limit:
			break
		open(index, amount, damage)
		count += 1
	return count


func open_boss(enemy: BigEnemy, amount: int, damage: float = 0.0) -> void:
	if amount <= 0 or not enemy.is_alive():
		return
	var status: BossStatus = enemy.status
	if rules.thins_blood and status.has_any():
		amount *= rules.thin_wounds
	var after: int = mini(status.wounds + amount, rules.boss_limit)
	status.wound_power += _get_power(damage) * (after - status.wounds)
	status.wounds = after
	if after * rules.weight >= rules.boss_limit:
		burst_boss(enemy)


## The same as burst(). It never takes a boss's last health.
func burst_boss(enemy: BigEnemy, per_wound: float = 0.0, keep: float = 0.0, source: StringName = SOURCE) -> int:
	var status: BossStatus = enemy.status
	var count: int = get_boss_count(enemy)
	if count == 0 or not enemy.is_alive():
		return 0
	var hit: HitInfo = _make_burst_hit(status.wound_power * rules.weight + per_wound * count, source)
	hit.kind = HitInfo.Kind.BLUNT
	hit.damage = minf(hit.damage, (enemy.health.get_current_health() - 1.0) / status.get_damage_scale())
	var left: int = floori(status.wounds * keep)
	status.wound_power *= float(left) / status.wounds
	status.wounds = left
	_show_burst(enemy.global_position, enemy.body_scale)
	enemy.take_hit(hit, Vector3.ZERO)
	enemy_burst.emit(enemy.global_position, count)
	return count


## Two enemies share their wounds: each then carries those of both. Full
## ones burst in the next tick.
func join(first: int, second: int) -> void:
	var agents: HordeAgents = _sim.agents
	if agents.healths[first] <= 0.0 or agents.healths[second] <= 0.0:
		return
	var count: int = agents.wounds[first] + agents.wounds[second]
	var power: float = agents.status_powers[_slot(first)] + agents.status_powers[_slot(second)]
	for index: int in [first, second]:
		_set_count(index, count, power)


## The same for a boss and a swarm enemy.
func join_boss(enemy: BigEnemy, index: int) -> void:
	var agents: HordeAgents = _sim.agents
	if agents.healths[index] <= 0.0 or not enemy.is_alive():
		return
	var status: BossStatus = enemy.status
	var count: int = status.wounds + agents.wounds[index]
	var power: float = status.wound_power + agents.status_powers[_slot(index)]
	_set_count(index, count, power)
	if count == 0:
		return
	status.wounds = mini(count, rules.boss_limit)
	status.wound_power = power * status.wounds / count
	if status.wounds * rules.weight >= rules.boss_limit:
		burst_boss(enemy)


## Called when a Bleeding enemy dies, or one dies to a hit that wounds.
func on_death(index: int) -> void:
	var agents: HordeAgents = _sim.agents
	_due.erase(agents.serials[index])
	SpilledBlood.of(_sim).spill(agents.positions[index], _DEATH_POOL)


## Called by HordeSim once per tick.
func step() -> void:
	_tick += 1
	_sprays = 0
	_burst_full_ones()
	_drip()


func _burst_full_ones() -> void:
	var done: int = 0
	for serial: int in _due.keys():
		if done >= _BURSTS_PER_TICK:
			return
		_due.erase(serial)
		var index: int = _sim.agents.find(serial)
		if index == -1:
			continue
		done += 1
		var place: Vector3 = _sim.agents.positions[index]
		var damage: float = _sim.agents.status_powers[_slot(index)] / (rules.limit * _DAMAGE_SHARE)
		var is_heavy: bool = _sim.is_agent_heavy(index)
		burst(index)
		if rules.is_ripe and not is_heavy:
			open_around(place, _RIPE_REACH, _RIPE_TARGETS, rules.ripe_wounds, damage)


func _drip() -> void:
	var agents: HordeAgents = _sim.agents
	var blood: SpilledBlood = null
	var drips: int = 0
	var gap: int = _FREE_DRIP_TICKS if rules.drips_freely else _DRIP_TICKS
	var most: int = _FREE_DRIPS_PER_TICK if rules.drips_freely else _DRIPS_PER_TICK
	for index in range(_tick % gap, agents.count, gap):
		var wounds: int = agents.wounds[index]
		if wounds == 0 or drips >= most:
			continue
		var is_open: bool = rules.open_pace < 1.0 and wounds >= rules.open_from
		if not is_open and not rules.drips_freely and randf() < 0.5:
			continue
		drips += 1
		if blood == null:
			blood = SpilledBlood.of(_sim)
		blood.spill(agents.positions[index], 0.0)
		if red_spikes != null:
			red_spikes.note_drip(index)
	if _tick % _DRIP_TICKS == 0:
		for enemy in Hits.get_big_enemies(_sim):
			if enemy.status.wounds > 0:
				SpilledBlood.of(_sim).spill(enemy.global_position, 0.0)
				if red_spikes != null:
					red_spikes.note_boss_drip(enemy)


func _make_burst_hit(damage: float, source: StringName) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.kind = HitInfo.Kind.CUT
	hit.school = Schools.School.BLOOD
	hit.damage = damage
	hit.force = _BURST_FORCE
	hit.lift = 0.9
	hit.cut_height = SliceRules.random_cut_height()
	hit.shreds = true
	hit.is_secondary = true
	hit.source = source
	return hit


func _show_burst(place: Vector3, size: float) -> void:
	SpilledBlood.of(_sim).spill(place, _BURST_POOL * size)
	_sprays += 1
	if _sprays > _SPRAYS_PER_TICK:
		return
	if _gore == null:
		_gore = DeathDirector.find(_sim)
	if _gore != null:
		_gore.bursts.fire(place + Vector3.UP * size, Vector3.UP, size * 1.7)
		_gore.splats.add(place, randf_range(1.6, 2.4) * size)
	BloodFx.ring(_sim, place, 1.5 * size)
	Sfx.play(&"kill", -4.0)


## Gives an enemy this many wounds, which hold `power` damage. Those above
## the limit are lost, and their damage with them.
func _set_count(index: int, count: int, power: float) -> void:
	var agents: HordeAgents = _sim.agents
	if count <= 0:
		return
	agents.wounds[index] = mini(count, rules.limit)
	agents.status_powers[_slot(index)] = power * agents.wounds[index] / count
	agents.status_times[_slot(index)] = INF
	agents.status_flags[index] |= _FLAG
	_sim.status.refresh_slow(index)
	if agents.wounds[index] * rules.weight >= rules.limit:
		_due[agents.serials[index]] = true


func _get_power(damage: float) -> float:
	return maxf(damage * _DAMAGE_SHARE, _LEAST_DAMAGE)


func _slot(index: int) -> int:
	return index * Status.COUNT + Status.Kind.BLEEDING
