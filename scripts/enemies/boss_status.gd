class_name BossStatus
extends RefCounted
## Status effects on one boss. The rules are listed in Status. A boss
## resists more than a swarm enemy:
##   A freeze makes it Brittle. See IceRules.
##   A chill never takes more than `_MAX_SLOW` of its speed.
##   Shocked arcs as it does on the swarm, but a boss never goes numb. See
##   ShockRules.
##   Marked, it gives Souls as it loses health. See MarkRules.
##   Ruptured, it never bursts. It is a drum for heavy blows. See RuptureRules.
##
## Owned by BigEnemy, which asks it about every hit and steps it once per
## tick.

const _MAX_SLOW: float = 0.5

## Seconds its armor stays melted (Fire Pillar): it takes more damage.
var melted_time: float = 0.0
## True while fire never goes out on it (Undying Flame).
var burns_on: bool = false
## Set by IceRules: what Brittle ice leaves of its speed, and whether other
## states wait while it lasts (Preserved).
var ice_pace: float = 1.0
var is_preserved: bool = false
## Set by RiftRules: what else a Corrupted boss takes, next to the share of
## the hit that Corrupted it. And what Void leaves of its speed.
var corrupt_extra: float = 0.0
var rift_pace: float = 1.0
## Set by Electrocution: what a current leaves of its speed.
var shock_pace: float = 1.0
## Set by weigh_down(): seconds that gravity makes it heavy, and the speed it has left.
var _weight_time: float = 0.0
var _weight_pace: float = 1.0
## Open wounds, and the damage they hold. Wounds changes both.
var wounds: int = 0
var wound_power: float = 0.0

var _times: PackedFloat32Array = PackedFloat32Array()
var _powers: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	_times.resize(Status.COUNT)
	_powers.resize(Status.COUNT)


## Applies the status a hit carries.
func apply(hit: HitInfo) -> void:
	var kind: int = hit.status
	var power: float = hit.status_power
	if kind == Status.Kind.NONE or kind == Status.Kind.BLEEDING:
		return
	put(kind, hit.status_time, power)


## Writes a status down as it is.
func put(kind: int, time: float, power: float) -> void:
	_times[kind] = maxf(_times[kind], time)
	_powers[kind] = maxf(_powers[kind], power)


## Ends a status before its time.
func clear(kind: int) -> void:
	_times[kind] = 0.0
	_powers[kind] = 0.0


## Seconds left of a status, and its strength.
func get_time(kind: int) -> float:
	return _times[kind]


func get_power(kind: int) -> float:
	return _powers[kind]


func has(kind: int) -> bool:
	return _times[kind] > 0.0


## True while it has a status other than Bleeding.
func has_any() -> bool:
	for time in _times:
		if time > 0.0:
			return true
	return ice_pace < 1.0


## What damage to the boss is multiplied by.
func get_damage_scale() -> float:
	var scale: float = 1.0
	if melted_time > 0.0:
		scale = BurnRules.MELTED_DAMAGE
	if _times[Status.Kind.CORRUPTED] > 0.0:
		scale *= 1.0 + minf(_powers[Status.Kind.CORRUPTED] + corrupt_extra, RiftRules.MOST_EXTRA)
	return scale


## What the boss's walking speed is multiplied by.
func get_speed_scale() -> float:
	if _times[Status.Kind.CHILLED] > 0.0:
		return minf(1.0 - minf(_powers[Status.Kind.CHILLED], _MAX_SLOW), ice_pace) * rift_pace * shock_pace * _get_weight_pace()
	return ice_pace * rift_pace * shock_pace * _get_weight_pace()


## Gravity Area. A boss loses half as much speed as a normal enemy.
func weigh_down(seconds: float, pace: float) -> void:
	_weight_time = seconds
	_weight_pace = lerpf(pace, 1.0, 0.5)


func _get_weight_pace() -> float:
	if _weight_time <= 0.0:
		return 1.0
	return _weight_pace


## Runs the timers. Returns the burn damage the boss takes this tick.
func step(delta: float) -> float:
	var burn: float = 0.0
	if _times[Status.Kind.BURNING] > 0.0:
		burn = _powers[Status.Kind.BURNING] * delta
	melted_time -= delta
	_weight_time -= delta
	for kind in Status.COUNT:
		if kind == Status.Kind.BURNING and burns_on:
			continue
		if is_preserved and kind != Status.Kind.CHILLED:
			continue
		if _times[kind] > 0.0:
			_times[kind] -= delta
			if _times[kind] <= 0.0:
				_powers[kind] = 0.0
	return burn
