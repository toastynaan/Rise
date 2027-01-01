class_name PlayerStats
extends Node
## The player's six attributes, every other bonus they hold, and what the
## two add up to.
##
## Add as a child of Player, named "Stats". It expects siblings named
## "Walk", "Jump", "Slide" and "Health".
##
## Points arrive two ways: a class adds points automatically on each level
## (add_points), and the player spends free points in the status window
## (spend_free_point). Passives and finds do not add points. They add a
## bonus of one kind with set_bonus().
##
## Nothing outside reads points to work out a number. It asks for a
## multiplier, for example get_hit_multiplier(). The formulas are in
## StatFormulas. The per-point numbers below are the only place that says
## what a point is worth.
##
## Many multipliers take a `grade`: how well a move uses that attribute. 1
## is all of it. See AbilityGrades.

signal changed

enum Attribute { MIGHT, DEXTERITY, INTELLIGENCE, AGILITY, VITALITY, LUCK }

## What a passive or a find can raise. Shares, such as 0.1 for +10%, except
## for PROJECTILES, EVASION, ARMOR, HEALTH, LUCK and EXTRA_JUMPS, which are
## amounts. SLIDE_KEEPING is the share of its usual loss a slide is spared.
##
## Trophies and passives are saved with these numbers, so a new kind goes at
## the end. How movement uses the last ones, and their limits: MovementGrowth.
enum Bonus { HIT_DAMAGE, ATTACK_SPEED, OVER_TIME, SIZE, DURATION, PROJECTILES, EVASION, ARMOR, HEALTH, LUCK, RUN_SPEED, EXPERIENCE, EXTRA_JUMPS, JUMP_HEIGHT, SLIDE_KEEPING }

const ATTRIBUTE_COUNT: int = 6
const NAMES: Array[String] = ["Might", "Dexterity", "Intelligence", "Agility", "Vitality", "Luck"]
const DESCRIPTIONS: Array[String] = [
	"+1% hit damage, +0.5% knockback",
	"+1% attack speed. Class skills recover 0.5% faster",
	"+1% damage over time: burns, wounds, pools and storms. Other states last longer",
	"+1 evasion, +0.4% run speed",
	"+6 max health, +0.05 health per second. Stronger summons and barriers",
	"Better cards and better finds",
]

@export var damage_per_might: float = 0.01
@export var knockback_per_might: float = 0.005
@export var speed_per_dexterity: float = 0.01
@export var skill_rate_per_dexterity: float = 0.005
@export var over_time_per_intelligence: float = 0.01
## States that deal no damage last longer instead.
@export var state_time_per_intelligence: float = 0.005
@export var evasion_per_agility: float = 1.0
@export var run_speed_per_agility: float = 0.004
@export var max_run_speed_from_agility: float = 0.4
@export var health_per_vitality: float = 6.0
@export var regeneration_per_vitality: float = 0.05
@export var summon_health_per_vitality: float = 0.01
## Vitality points needed for one more summon, and the most it can give.
@export var vitality_per_summon: int = 25
@export var max_summon_bonus: int = 10

var points: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0])
var free_points: int = 0

## Bonus kind to a dictionary of source name to amount. See set_bonus.
var _bonuses: Dictionary = {}
## Extra attack speed from effects that come and go, by name. See set_haste.
var _haste: Dictionary = {}
## The same for the abilities of one school.
var _school_rates: Dictionary = {}
var _base_max_health: float = 0.0

@onready var _movement: MovementGrowth = MovementGrowth.new(self)
@onready var _health: HealthComponent = $"../Health"


func _ready() -> void:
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


## Sets what one source adds to a kind of bonus. 0 takes it away. `source`
## is any name of its own, so the same source never counts twice.
func set_bonus(source: StringName, kind: Bonus, amount: float) -> void:
	if not _bonuses.has(kind):
		_bonuses[kind] = {}
	if is_zero_approx(amount):
		_bonuses[kind].erase(source)
	else:
		_bonuses[kind][source] = amount
	_apply()


## Everything passives and finds add to one kind of bonus.
func get_bonus(kind: Bonus) -> float:
	var total: float = 0.0
	for amount: float in _bonuses.get(kind, {}).values():
		total += amount
	return total


## True when more of this bonus would give nothing. Shrines and chests do not
## offer it then.
func is_at_limit(kind: Bonus) -> bool:
	return _movement.is_at_limit(kind)


## Puts back points carried over from the floor below.
func restore(carried_points: PackedInt32Array, carried_free_points: int) -> void:
	points = carried_points.duplicate()
	free_points = carried_free_points
	_apply()


## What the damage of a hit is multiplied by.
func get_hit_multiplier(grade: float = 1.0) -> float:
	return StatFormulas.get_scale(points[Attribute.MIGHT] * damage_per_might + get_bonus(Bonus.HIT_DAMAGE), grade)


## The same for damage that keeps coming: burns, wounds, pools, storms.
func get_over_time_multiplier(grade: float = 1.0) -> float:
	return StatFormulas.get_scale(points[Attribute.INTELLIGENCE] * over_time_per_intelligence + get_bonus(Bonus.OVER_TIME), grade)


func get_knockback_multiplier() -> float:
	return 1.0 + points[Attribute.MIGHT] * knockback_per_might


## How fast the automatic abilities' cooldowns run. 1 is normal.
func get_cooldown_rate(grade: float = 1.0) -> float:
	var bonus: float = points[Attribute.DEXTERITY] * speed_per_dexterity + get_bonus(Bonus.ATTACK_SPEED)
	for share: float in _haste.values():
		bonus += share
	return StatFormulas.get_scale(bonus, grade)


## Speeds up the automatic abilities for as long as it is set. 0.3 is 30%
## faster, 0 ends it. `source` is any name of its own.
func set_haste(source: StringName, share: float) -> void:
	if share > 0.0:
		_haste[source] = share
	else:
		_haste.erase(source)


## Speeds up running for as long as it is set, on top of everything that
## lasts. 0.4 is 40% faster, 0 ends it.
func set_pace(source: StringName, share: float) -> void:
	_movement.set_pace(source, share)


## The run speed that Agility adds, as a share.
func get_agility_run_share() -> float:
	return minf(points[Attribute.AGILITY] * run_speed_per_agility, max_run_speed_from_agility)


## Makes the automatic abilities of one school recover `rate` times as fast.
## 1 ends it.
func set_school_rate(school: int, rate: float) -> void:
	_school_rates[school] = rate


func get_school_rate(school: int, grade: float = 1.0) -> float:
	return get_cooldown_rate(grade) * float(_school_rates.get(school, 1.0))


## How fast the class and movement skills recover.
func get_skill_rate() -> float:
	return 1.0 + points[Attribute.DEXTERITY] * skill_rate_per_dexterity


## What every radius and width is multiplied by. Only passives and finds
## raise it. See StatFormulas.get_length_scale().
func get_area_multiplier() -> float:
	return StatFormulas.get_length_scale(get_bonus(Bonus.SIZE))


## How much longer things stay. Only passives and finds raise it.
func get_duration_multiplier() -> float:
	return StatFormulas.get_scale(get_bonus(Bonus.DURATION))


## How much longer a state lasts that deals no damage, such as Frozen.
func get_state_time_multiplier(grade: float = 1.0) -> float:
	return StatFormulas.get_scale(points[Attribute.INTELLIGENCE] * state_time_per_intelligence, grade)


func get_summon_damage_multiplier() -> float:
	return get_hit_multiplier()


func get_summon_health_multiplier() -> float:
	return 1.0 + points[Attribute.VITALITY] * summon_health_per_vitality


## Extra summons the army may hold.
func get_summon_bonus() -> int:
	return mini(floori(float(points[Attribute.VITALITY]) / vitality_per_summon), max_summon_bonus)


## The chance that a card or a find is better than usual.
func get_luck_chance() -> float:
	return StatFormulas.get_luck_chance(points[Attribute.LUCK] + get_bonus(Bonus.LUCK))


## What experience is multiplied by.
func get_experience_multiplier() -> float:
	return StatFormulas.get_scale(get_bonus(Bonus.EXPERIENCE))


## The share of the crowd's push and slowdown that still reaches the player.
func get_crowd_share() -> float:
	return StatFormulas.get_armor_scale(get_bonus(Bonus.ARMOR))


## Pushes the bonuses onto the nodes that own those numbers.
func _apply() -> void:
	_movement.apply()
	_health.max_health = _base_max_health + points[Attribute.VITALITY] * health_per_vitality + get_bonus(Bonus.HEALTH)
	_health.damage_scale = StatFormulas.get_armor_scale(get_bonus(Bonus.ARMOR))
	_health.evade_chance = StatFormulas.get_evade_chance(points[Attribute.AGILITY] * evasion_per_agility + get_bonus(Bonus.EVASION))
	changed.emit()
