class_name PlayerStats
extends Node
## The player's four attributes and everything worked out from them.
##
## Add as a child of Player, named "Stats". It expects siblings named
## "Walk", "Jump" and "Health".
##
## Points arrive two ways: a class adds points automatically on each level
## (add_points), and the player spends free points in the status window
## (spend_free_point).
##
## Abilities never read attributes directly. They ask for a multiplier,
## for example get_damage_multiplier(). The per-point numbers below are the
## only place that says what a point is worth.

signal changed

enum Attribute { MIGHT, VITALITY, AGILITY, SPIRIT }

const ATTRIBUTE_COUNT: int = 4
const NAMES: Array[String] = ["Might", "Vitality", "Agility", "Spirit"]
const DESCRIPTIONS: Array[String] = [
	"+3% damage, +3% knockback and throw force",
	"+8 max health, +0.1 health per second",
	"+1.5% run speed, +2% jump height, faster cooldowns",
	"+3% area and duration, +5% summon damage and health, +1 skeleton warrior per 3 points",
]

@export var damage_per_might: float = 0.03
@export var knockback_per_might: float = 0.03
@export var health_per_vitality: float = 8.0
@export var regeneration_per_vitality: float = 0.1
@export var speed_per_agility: float = 0.015
@export var jump_per_agility: float = 0.02
@export var cooldown_per_agility: float = 0.015
@export var area_per_spirit: float = 0.03
@export var duration_per_spirit: float = 0.03
## Summons hit with Spirit, not Might.
@export var summon_damage_per_spirit: float = 0.05
@export var summon_health_per_spirit: float = 0.05
## Spirit points needed for one more skeleton warrior.
@export var spirit_per_summon: int = 3

var points: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
var free_points: int = 0

var _base_run_speed: float = 0.0
var _base_jump_height: float = 0.0
var _base_max_health: float = 0.0

@onready var _walk: PlayerWalk = $"../Walk"
@onready var _jump: PlayerJump = $"../Jump"
@onready var _health: HealthComponent = $"../Health"


func _ready() -> void:
	_base_run_speed = _walk.run_speed
	_base_jump_height = _jump.jump_height
	_base_max_health = _health.max_health


func _physics_process(delta: float) -> void:
	var regeneration: float = points[Attribute.VITALITY] * regeneration_per_vitality
	if regeneration > 0.0:
		_health.heal(regeneration * delta)


func get_points(attribute: Attribute) -> int:
	return points[attribute]


func add_points(attribute: Attribute, amount: int) -> void:
	if amount == 0:
		return
	points[attribute] += amount
	_apply()


func grant_free_points(amount: int) -> void:
	free_points += amount
	changed.emit()


func spend_free_point(attribute: Attribute) -> bool:
	if free_points <= 0:
		return false
	free_points -= 1
	add_points(attribute, 1)
	return true


## Puts back points carried over from the floor below.
func restore(carried_points: PackedInt32Array, carried_free_points: int) -> void:
	points = carried_points.duplicate()
	free_points = carried_free_points
	_apply()


func get_damage_multiplier() -> float:
	return 1.0 + points[Attribute.MIGHT] * damage_per_might


func get_knockback_multiplier() -> float:
	return 1.0 + points[Attribute.MIGHT] * knockback_per_might


## How fast cooldowns run. 1 is normal, 1.3 is 30% faster. A cooldown can
## never reach zero this way.
func get_cooldown_rate() -> float:
	return 1.0 + points[Attribute.AGILITY] * cooldown_per_agility


func get_area_multiplier() -> float:
	return 1.0 + points[Attribute.SPIRIT] * area_per_spirit


func get_duration_multiplier() -> float:
	return 1.0 + points[Attribute.SPIRIT] * duration_per_spirit


func get_summon_damage_multiplier() -> float:
	return 1.0 + points[Attribute.SPIRIT] * summon_damage_per_spirit


func get_summon_health_multiplier() -> float:
	return 1.0 + points[Attribute.SPIRIT] * summon_health_per_spirit


## Extra skeleton warriors the army may hold, from Spirit.
func get_summon_bonus() -> int:
	return points[Attribute.SPIRIT] / spirit_per_summon


## Pushes the attribute bonuses onto the nodes that own those numbers.
func _apply() -> void:
	_walk.run_speed = _base_run_speed * (1.0 + points[Attribute.AGILITY] * speed_per_agility)
	_jump.jump_height = _base_jump_height * (1.0 + points[Attribute.AGILITY] * jump_per_agility)
	_health.max_health = _base_max_health + points[Attribute.VITALITY] * health_per_vitality
	changed.emit()
