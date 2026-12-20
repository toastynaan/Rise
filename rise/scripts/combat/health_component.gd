class_name HealthComponent
extends Node
## Health for anything that can take damage: the player, enemies, props.
##
## Add as a child node named "Health". Damage normally arrives through a
## Hurtbox, which calls take_damage(). Listen to the signals to react.

signal health_changed(current: float, maximum: float)
signal died

## Raising this while the game runs also heals by the amount added.
@export var max_health: float = 100.0:
	set = set_max_health
## Share of incoming damage that is ignored. 0 is none, 0.5 is half.
@export_range(0.0, 0.9) var armor: float = 0.0

var _current_health: float = 0.0
var _is_dead: bool = false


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


func take_damage(amount: float) -> void:
	if _is_dead or amount <= 0.0:
		return

	var damage_taken: float = amount * (1.0 - armor)
	_current_health = maxf(_current_health - damage_taken, 0.0)
	health_changed.emit(_current_health, max_health)

	if _current_health <= 0.0:
		_is_dead = true
		died.emit()
