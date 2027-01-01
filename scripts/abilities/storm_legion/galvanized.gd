class_name Galvanized
extends Node3D
## The summons with a current in them (Storm Legion). For some seconds one
## leaps up to 8 m at its next enemy, moves twice as fast, and leaves what
## it hits Shocked.
##
##   galvanized.charge(summon, 5.0)
##   galvanized.has(summon)
##
## ArmyBrain reads the speed from Summon.haste, and ArmySim.make_hit() the
## charge from Summon.shock_power. Archers do not leap. They shoot twice as
## fast.
##
## Traits handled here:
##   passed_along   a charge that ends jumps to the nearest summon without
##                  one, up to three times

const SECONDS: float = 5.0
const LEAP_REACH: float = 8.0
const _HASTE: float = 2.0
const _SHOCK_POWER: float = 6.0
const _LEAP_TIME: float = 0.34
const _LEAP_WAIT: float = 1.1
const _LEAP_HEIGHT: float = 1.7
## Whoever stands nearer than this needs no leap.
const _NEAR: float = 1.7
const _LAND_RADIUS: float = 1.3
const _LAND_SHARE: float = 1.2
const _LEAPS_PER_TICK: int = 3
const _CRACKLE_TICKS: int = 7
const _MOST_CRACKLES: int = 14
const _PASS_REACH: float = 12.0
const _MOST_PASSES: int = 3
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)


class Charge:
	var summon: Summon
	var left: float
	var passes: int = 0
	var leap_wait: float = 0.0
	## Seconds into a leap, or -1.
	var leap: float = -1.0
	var from: Vector3
	var to: Vector3


var army: ArmySim
## Counted for tests.
var leap_count: int = 0
var pass_count: int = 0

var _charges: Array[Charge] = []


func has(summon: Summon) -> bool:
	return _find(summon) != null


func count() -> int:
	return _charges.size()


func charge(summon: Summon, seconds: float, passes: int = 0) -> void:
	var found: Charge = _find(summon)
	if found == null:
		found = Charge.new()
		found.summon = summon
		found.leap_wait = randf_range(0.0, 0.25)
		_charges.append(found)
	found.left = maxf(found.left, seconds)
	found.passes = passes
	summon.haste = _HASTE
	summon.shock_power = _SHOCK_POWER * army.player.stats.get_summon_damage_multiplier()


func let_all_go() -> void:
	for one in _charges:
		_calm(one)
	_charges.clear()


func _physics_process(delta: float) -> void:
	var leaps: int = 0
	for n in range(_charges.size() - 1, -1, -1):
		var one: Charge = _charges[n]
		var summon: Summon = one.summon
		one.left -= delta
		var is_gone: bool = not summon.is_alive() or not army.summons.has(summon)
		if is_gone or (one.left <= 0.0 and one.leap < 0.0):
			_calm(one)
			_charges.remove_at(n)
			if army.has_trait(&"passed_along"):
				_pass_on(one)
			continue
		if one.leap >= 0.0:
			_fly(one, delta)
			continue
		one.leap_wait -= delta
		if summon.type.attack == SummonType.Attack.RANGED:
			summon.attack_wait -= delta
		elif leaps < _LEAPS_PER_TICK and one.leap_wait <= 0.0 and summon.is_up() and not summon.is_led:
			one.leap_wait = 0.15
			leaps += int(_try_leap(one))
	_crackle()


func _try_leap(one: Charge) -> bool:
	var summon: Summon = one.summon
	if LightningTargets.nearest(army, summon.position, _NEAR + summon.type.radius) != null:
		return false
	var foe: Foe = LightningTargets.nearest(army, summon.position, LEAP_REACH)
	if foe == null:
		return false
	var to: Vector3 = foe.get_position()
	var way: Vector3 = (to - summon.position).slide(Vector3.UP)
	var gap: float = 0.8 + summon.type.radius
	if foe.get_boss() != null:
		gap += foe.get_boss().radius
	to -= way.normalized() * gap
	var nav: NavGrid = army.horde.nav
	if not nav.is_walkable_at(to) or not nav.has_clear_line(summon.position, to):
		return false
	to.y = nav.height_at(to)
	one.leap = 0.0
	one.from = summon.position
	one.to = to
	summon.is_led = true
	summon.face(way)
	leap_count += 1
	LightningFx.sparks(army, summon.position + _CHEST)
	return true


func _fly(one: Charge, delta: float) -> void:
	var summon: Summon = one.summon
	if summon.state != Summon.State.STANDING:
		# Force has thrown it, or something else took it.
		one.leap = -1.0
		summon.is_led = false
		return
	one.leap += delta
	var share: float = minf(one.leap / _LEAP_TIME, 1.0)
	var before: Vector3 = summon.position
	summon.position = one.from.lerp(one.to, share) + Vector3.UP * sin(share * PI) * _LEAP_HEIGHT * sqrt(summon.size)
	summon.arms = 0.15 + 0.35 * share
	LightningBolts.draw(army, before + _CHEST * summon.size, summon.position + _CHEST * summon.size, 0.3, 0.2, 0.4, LightningBolts.COLD)
	if share >= 1.0:
		_land(one)


func _land(one: Charge) -> void:
	var summon: Summon = one.summon
	one.leap = -1.0
	one.leap_wait = _LEAP_WAIT
	summon.is_led = false
	summon.arms = 0.0
	summon.attack_wait = 0.0
	var hit: HitInfo = army.make_hit(summon, summon.type.contact_damage * _LAND_SHARE)
	hit.force = 5.0
	Hits.circle(army, summon.position, _LAND_RADIUS + summon.type.radius, hit)
	LightningFx.burst(army, summon.position, 1.2 + summon.type.radius)
	Sfx.play(&"bolt", -14.0)


## A few of them at a time have a current running over them.
func _crackle() -> void:
	if Engine.get_physics_frames() % _CRACKLE_TICKS != 0:
		return
	var shown: int = 0
	for one in _charges:
		var summon: Summon = one.summon
		if shown >= _MOST_CRACKLES or summon.get_depth() > 0.5:
			continue
		shown += 1
		var turn: float = randf() * TAU
		var out: Vector3 = Vector3(cos(turn), 0.0, sin(turn)) * 0.34 * summon.size
		LightningBolts.draw(army, summon.position + out + Vector3.UP * 0.1, summon.position - out * 0.8 + Vector3.UP * 1.75 * summon.size, 0.24, 0.13, 0.7, LightningBolts.COLD)


## Passed Along. The charge jumps on, and strikes who stands in between.
func _pass_on(one: Charge) -> void:
	if one.passes >= _MOST_PASSES:
		return
	var next: Summon = null
	var best: float = _PASS_REACH
	for summon in army.summons:
		var gap: float = summon.position.distance_to(one.summon.position)
		if gap < best and summon != one.summon and summon.is_up() and not summon.is_led and not has(summon):
			best = gap
			next = summon
	if next == null:
		return
	pass_count += 1
	charge(next, SECONDS, one.passes + 1)
	var from: Vector3 = one.summon.position
	LightningBolts.draw(army, from + _CHEST, next.position + _CHEST, 0.42, 0.3, 0.7, LightningBolts.COLD)
	var hit: HitInfo = army.make_hit(next, next.type.contact_damage)
	hit.is_secondary = true
	for foe in LightningTargets.along(army, from, next.position, 0.8, {}):
		foe.strike(hit, Vector3.ZERO)


func _calm(one: Charge) -> void:
	one.summon.haste = 1.0
	one.summon.shock_power = 0.0
	if one.leap >= 0.0:
		one.leap = -1.0
		one.summon.is_led = false
		one.summon.arms = 0.0


func _find(summon: Summon) -> Charge:
	for one in _charges:
		if one.summon == summon:
			return one
	return null
