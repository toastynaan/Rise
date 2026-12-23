class_name PlayerStats
extends Node
## The player's six attributes and everything worked out from them.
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
## only place that says what a point is worth. Every percentage is added
## to the base value. None of them compound.

signal changed

enum Attribute { MIGHT, INTELLIGENCE, AGILITY, VITALITY, WISDOM, FORTITUDE }

const ATTRIBUTE_COUNT: int = 6
const NAMES: Array[String] = ["Might", "Intelligence", "Agility", "Vitality", "Wisdom", "Fortitude"]
const DESCRIPTIONS: Array[String] = [
	"+2% physical damage (Blade, Force, Ki), +1% knockback",
	"+2% magical damage (every other school)",
	"+0.5% attack speed, +0.2% run speed, +0.1% chance to evade",
	"+6 max health, +0.05 health per second",
	"+2% summon damage and health, +0.5% duration and skill recovery, one more summon every 25 points",
	"Armor, +1.5% Aegis damage, +1 barrier, and the crowd pushes and slows you less",
]
## The schools whose damage grows with Might. The rest use Intelligence.
const _PHYSICAL: Array[int] = [Schools.School.BLADE, Schools.School.FORCE, Schools.School.KI]

@export var damage_per_point: float = 0.02
## Less than Might gives, because the same point also protects.
@export var aegis_damage_per_fortitude: float = 0.01
@export var knockback_per_might: float = 0.01
@export var health_per_vitality: float = 6.0
@export var regeneration_per_vitality: float = 0.05
@export var speed_per_agility: float = 0.002
@export var max_speed_bonus: float = 0.4
@export var cooldown_per_agility: float = 0.005
@export var evade_per_agility: float = 0.001
@export var max_evade: float = 0.25
@export var summon_power_per_wisdom: float = 0.02
@export var duration_per_wisdom: float = 0.005
@export var max_duration_bonus: float = 1.0
@export var skill_rate_per_wisdom: float = 0.005
## Wisdom points needed for one more summon, and the most it can give.
@export var wisdom_per_summon: int = 25
@export var max_summon_bonus: int = 10
## Damage taken is multiplied by this / (this + Fortitude).
@export var armor_half_point: float = 200.0

var points: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0])
var free_points: int = 0

## Extra attack speed from effects that come and go, by name. See set_haste.
var _haste: Dictionary = {}
## The same for run speed, and for the abilities of one school.
var _pace: Dictionary = {}
var _school_rates: Dictionary = {}
var _base_run_speed: float = 0.0
var _base_max_health: float = 0.0

@onready var _walk: PlayerWalk = $"../Walk"
@onready var _health: HealthComponent = $"../Health"


func _ready() -> void:
	_base_run_speed = _walk.run_speed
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


## What a school's damage is multiplied by.
func get_damage_multiplier(school: int = Schools.School.BLADE) -> float:
	if school == Schools.School.AEGIS:
		return 1.0 + points[Attribute.FORTITUDE] * aegis_damage_per_fortitude
	var attribute: Attribute = Attribute.INTELLIGENCE
	if school in _PHYSICAL:
		attribute = Attribute.MIGHT
	return 1.0 + points[attribute] * damage_per_point


func get_knockback_multiplier() -> float:
	return 1.0 + points[Attribute.MIGHT] * knockback_per_might


## How fast the automatic abilities' cooldowns run. 1 is normal.
func get_cooldown_rate() -> float:
	var rate: float = 1.0 + points[Attribute.AGILITY] * cooldown_per_agility
	for share: float in _haste.values():
		rate += share
	return rate


## Speeds up the automatic abilities for as long as it is set. 0.3 is 30%
## faster, 0 ends it. `source` is any name of its own.
func set_haste(source: StringName, share: float) -> void:
	if share > 0.0:
		_haste[source] = share
	else:
		_haste.erase(source)


## Speeds up running for as long as it is set, on top of Agility. 0.4 is
## 40% faster, 0 ends it.
func set_pace(source: StringName, share: float) -> void:
	if is_equal_approx(_pace.get(source, 0.0), share):
		return
	_pace[source] = share
	_apply_run_speed()


## Makes the automatic abilities of one school recover `rate` times as fast.
## 1 ends it.
func set_school_rate(school: int, rate: float) -> void:
	_school_rates[school] = rate


func get_school_rate(school: int) -> float:
	return get_cooldown_rate() * float(_school_rates.get(school, 1.0))


## How fast the class and movement skills recover.
func get_skill_rate() -> float:
	return 1.0 + points[Attribute.WISDOM] * skill_rate_per_wisdom


## No attribute raises area: it would cover the screen by level 100. Area
## grows with ability ranks, and one day with items.
func get_area_multiplier() -> float:
	return 1.0


func get_duration_multiplier() -> float:
	return 1.0 + minf(points[Attribute.WISDOM] * duration_per_wisdom, max_duration_bonus)


func get_summon_damage_multiplier() -> float:
	return 1.0 + points[Attribute.WISDOM] * summon_power_per_wisdom


func get_summon_health_multiplier() -> float:
	return 1.0 + points[Attribute.WISDOM] * summon_power_per_wisdom


## Extra summons the army may hold.
func get_summon_bonus() -> int:
	return mini(floori(float(points[Attribute.WISDOM]) / wisdom_per_summon), max_summon_bonus)


## The share of the crowd's push and slowdown that still reaches the player.
func get_crowd_share() -> float:
	return _get_armor_scale()


func _get_armor_scale() -> float:
	return armor_half_point / (armor_half_point + points[Attribute.FORTITUDE])


## Pushes the attribute bonuses onto the nodes that own those numbers.
func _apply() -> void:
	var agility: int = points[Attribute.AGILITY]
	_apply_run_speed()
	_health.max_health = _base_max_health + points[Attribute.VITALITY] * health_per_vitality
	_health.damage_scale = _get_armor_scale()
	_health.evade_chance = minf(agility * evade_per_agility, max_evade)
	changed.emit()


func _apply_run_speed() -> void:
	var share: float = minf(points[Attribute.AGILITY] * speed_per_agility, max_speed_bonus)
	for extra: float in _pace.values():
		share += extra
	_walk.run_speed = _base_run_speed * (1.0 + share)
