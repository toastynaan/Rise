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

var _current_health: float = 0.0
var _is_dead: bool = false
## Damage is ignored until this physics tick. Counting ticks, not clock
## time, keeps it right when the game is paused, slowed or sped up.
var _blocked_until_tick: int = 0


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


func heal(amount: float) -> void:
	if _is_dead or amount <= 0.0:
		return
	_current_health = minf(_current_health + amount, max_health)
	health_changed.emit(_current_health, max_health)


## Ignores damage for a short time, for example during a dodge.
func block_damage_for(seconds: float) -> void:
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


func take_damage(amount: float) -> void:
	if _is_dead or invulnerable or amount <= 0.0:
		return
	if Engine.get_physics_frames() < _blocked_until_tick:
		return

	_current_health = maxf(_current_health - amount, 0.0)
	health_changed.emit(_current_health, max_health)
	damaged.emit(amount)
	if grace_after_hit > 0.0:
		block_damage_for(grace_after_hit)

	if _current_health <= 0.0:
		_is_dead = true
		died.emit()
