class_name PlayerPassives
extends Node
## The simple passives the player has picked, and which of them are upgraded.
##
## Add as a child of Player, named "Passives". It expects siblings named
## "Stats", "Classes" and "Experience".
##
## Passives come only from classes: one pick for each rarity, so 1 at Common
## and 6 at Mythic. A pick is a new passive of the class, or the upgrade of
## one the player holds. They stay when the class changes. EvolutionFlow asks
## count_owed() after each evolution, and puts the choice on screen.
##
## What they give goes to PlayerStats as a bonus. Most of it grows with the
## player's level.

signal changed

const POOL: SimplePassiveList = preload("res://resources/classes/simple_passives.tres")
## The stronger versions of rules that classes give. Those classes are not
## converted to simple passives yet. The scripts of the rules ask this list.
const UPGRADES: PassiveUpgradeList = preload("res://resources/classes/passive_upgrades.tres")

var _held: Array[StringName] = []
var _upgraded: Array[StringName] = []

@onready var _stats: PlayerStats = $"../Stats"
@onready var _classes: PlayerClasses = $"../Classes"
@onready var _experience: Experience = $"../Experience"


func _ready() -> void:
	_experience.leveled_up.connect(func(_level: int) -> void: _apply())


func get_held() -> Array[StringName]:
	return _held


func get_upgraded() -> Array[StringName]:
	return _upgraded


func has(id: StringName) -> bool:
	return id in _held


func is_upgraded(id: StringName) -> bool:
	return id in _upgraded


## How many picks the class still owes the player.
func count_owed() -> int:
	if _classes.current == null:
		return 0
	return maxi(_classes.tier + 1 - _held.size() - _upgraded.size(), 0)


## What the next pick can be: the passives of the class the player does not
## have, and every one they hold that has no upgrade yet.
func deal() -> Array[SimplePassive]:
	var result: Array[SimplePassive] = []
	for id in _classes.current.passives:
		var passive: SimplePassive = POOL.find(id)
		if not has(id) and _classes.tier >= passive.lowest_tier:
			result.append(passive)
	for id in _held:
		if not is_upgraded(id):
			result.append(POOL.find(id))
	return result


## Gives a passive, or its upgrade if the player holds it.
func take(id: StringName) -> void:
	if has(id):
		_upgraded.append(id)
	else:
		_held.append(id)
	_apply()
	changed.emit()


## Puts back passives carried over from the floor below.
func restore(held: Array[StringName], upgraded: Array[StringName]) -> void:
	_held = held.duplicate()
	_upgraded = upgraded.duplicate()
	_apply()
	changed.emit()


## Forgets one passive, or all of them. For the training menu.
func drop(id: StringName) -> void:
	_held.erase(id)
	_upgraded.erase(id)
	_apply()
	changed.emit()


func clear() -> void:
	for id: StringName in _held.duplicate():
		drop(id)


func _apply() -> void:
	for passive in POOL.passives:
		var amount: float = 0.0
		if has(passive.id):
			amount = passive.get_amount(_experience.level, is_upgraded(passive.id))
		_stats.set_bonus(StringName("passive_" + passive.id), passive.bonus, amount)
