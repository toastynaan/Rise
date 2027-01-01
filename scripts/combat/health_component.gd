class_name HealthComponent
extends Node
## Health for a scene node that can take damage: the player, mini-bosses
## and the guardian. Swarm enemies do not use this. Their health
## is a number inside HordeAgents.
##
## Add as a child node named "Health". Listen to the signals to react.

signal health_changed(current: float, maximum: float)
signal damaged(amount: float)
signal died

## Raising this while the game runs also heals by the amount added.
@export var max_health: float = 100.0:
	set = set_max_health
## While true, damage is ignored. Used by the debug god mode.
@export var invulnerable: bool = false

## Seconds after being hurt during which more damage is ignored. On the
## player this stops a crowd from landing all its hits in one instant.
@export var grace_after_hit: float = 0.0

## Damage taken is multiplied by this. Armor lowers it.
var damage_scale: float = 1.0
## The chance, from 0 to 1, that a hit misses altogether. From Agility.
var evade_chance: float = 0.0

## Absorbs damage before health does. Made by the Blood Reaper.
var shell: float = 0.0
## If set, asked before damage kills. Returning true keeps a sliver of
## health. Used by Too Angry to Die.
var refuse_death: Callable
## If set, called with the damage of a hit. Returns what is left for this
## body, and others bear the rest. Used by Bloodbound.
var share_damage: Callable
## If set, asked about a blow that would land. Returning true lets it miss.
## Used by Afterimage's Never There.
var turn_aside: Callable
## If set, called with the damage of every blow that lands, after armor. Returns
## what is left for health. Used by AegisBarrier.
var guard: Callable

## More numbers that damage taken is multiplied by. See set_harm_scale().
var _harm_scales: Dictionary = {}
var _current_health: float = 0.0
var _is_dead: bool = false
## Damage is ignored until this physics tick. Counting ticks, not clock
## time, keeps it right when the game is paused, slowed or sped up.
var _blocked_until_tick: int = 0
## The same without the grace after a hit. A blow in this time is a miss.
var _safe_until_tick: int = 0


func _ready() -> void:
	_current_health = max_health


func get_current_health() -> float:
	return _current_health


## Health as a fraction from 0 (dead) to 1 (full). Handy for health bars.
func get_ratio() -> float:
	if max_health <= 0.0:
		return 0.0
	return _current_health / max_health


func is_dead() -> bool:
	return _is_dead


func set_max_health(value: float) -> void:
	var increase: float = value - max_health
	max_health = value
	if is_node_ready():
		_current_health = clampf(_current_health + maxf(increase, 0.0), 0.0, max_health)
		health_changed.emit(_current_health, max_health)


## Sets the health left as a share of the most it can have.
func set_ratio(share: float) -> void:
	_current_health = clampf(share, 0.01, 1.0) * max_health
	health_changed.emit(_current_health, max_health)


func heal(amount: float) -> void:
	if _is_dead or amount <= 0.0:
		return
	_current_health = minf(_current_health + amount, max_health)
	health_changed.emit(_current_health, max_health)


## Takes health that the player gives up. Nothing protects from it, it is
## not damage, and it never kills.
func spend(amount: float) -> void:
	if _is_dead or amount <= 0.0:
		return
	_current_health = maxf(_current_health - amount, minf(1.0, _current_health))
	health_changed.emit(_current_health, max_health)


## Multiplies damage taken for as long as it is set. 0.5 halves it, 1 ends
## it. `source` is any name of its own.
func set_harm_scale(source: StringName, scale: float) -> void:
	if is_equal_approx(scale, 1.0):
		_harm_scales.erase(source)
	else:
		_harm_scales[source] = scale


## Ignores damage for a short time, for example during a dodge.
func block_damage_for(seconds: float) -> void:
	_start_grace(seconds)
	_safe_until_tick = maxi(_safe_until_tick, _blocked_until_tick)


## True while blows go past, for example during a dodge.
func is_safe() -> bool:
	return Engine.get_physics_frames() < _safe_until_tick


func _start_grace(seconds: float) -> void:
	var ticks: int = ceili(seconds * Engine.physics_ticks_per_second)
	_blocked_until_tick = maxi(_blocked_until_tick, Engine.get_physics_frames() + ticks)


## Kills outright, ignoring every kind of protection.
func kill() -> void:
	if _is_dead:
		return
	_current_health = 0.0
	_is_dead = true
	health_changed.emit(_current_health, max_health)
	died.emit()


## Returns false if the blow missed: evaded, turned aside, or in a moment in
## which nothing can hurt the body.
func take_damage(amount: float) -> bool:
	if _is_dead or invulnerable or amount <= 0.0:
		return true
	if Engine.get_physics_frames() < _blocked_until_tick:
		return not is_safe()
	if evade_chance > 0.0 and randf() < evade_chance:
		return false
	if turn_aside.is_valid() and turn_aside.call():
		return false

	amount *= damage_scale
	for scale: float in _harm_scales.values():
		amount *= scale
	if guard.is_valid():
		amount = guard.call(amount)
		if amount <= 0.0:
			_start_grace(grace_after_hit)
			return true
	if share_damage.is_valid():
		amount = share_damage.call(amount)
		if amount <= 0.0:
			_start_grace(grace_after_hit)
			return true
	if shell > 0.0:
		var absorbed: float = minf(shell, amount)
		shell -= absorbed
		amount -= absorbed
		if amount <= 0.0:
			_start_grace(grace_after_hit)
			return true
	_current_health = maxf(_current_health - amount, 0.0)
	if _current_health <= 0.0 and refuse_death.is_valid() and refuse_death.call():
		_current_health = 1.0
	health_changed.emit(_current_health, max_health)
	damaged.emit(amount)
	if grace_after_hit > 0.0:
		_start_grace(grace_after_hit)

	if _current_health <= 0.0:
		_is_dead = true
		died.emit()
	return true
