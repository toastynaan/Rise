class_name PlayerPassives
extends Node
## The passives the player has picked, and which of them are upgraded.
##
## Add as a child of Player, named "Passives". It expects siblings named
## "Traits" and "Classes".
##
## Passives come only from classes. How many a rarity holds is in
## EvolutionRules. They stay when the class changes. LevelUpFlow asks
## count_owed() and count_owed_upgrades() after each evolution, and puts
## the choices on screen.

signal changed

const UPGRADES: PassiveUpgradeList = preload("res://resources/classes/passive_upgrades.tres")
## How many passives one pick shows.
const OFFER_COUNT: int = 3

var _held: Array[Passive] = []
var _upgraded: Array[StringName] = []

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _traits: PlayerTraits = $"../Traits"
@onready var _classes: PlayerClasses = $"../Classes"


func get_held() -> Array[Passive]:
	return _held


func get_upgraded() -> Array[StringName]:
	return _upgraded


func is_upgraded(id: StringName) -> bool:
	return id in _upgraded


## How many passives the class still owes the player.
func count_owed() -> int:
	if _classes.current == null:
		return 0
	return maxi(EvolutionRules.PASSIVE_COUNTS[_classes.tier] - _held.size(), 0)


func count_owed_upgrades() -> int:
	if _classes.current == null:
		return 0
	return maxi(EvolutionRules.UPGRADE_COUNTS[_classes.tier] - _upgraded.size(), 0)


## Up to three passives of the player's class that they do not have.
func deal() -> Array[Passive]:
	var open: Array[Passive] = []
	for passive in PassivePool.get_passives(_classes.current, _classes.catalog, _player.ability_pool):
		if not _traits.has(passive.id):
			open.append(passive)
	open.shuffle()
	return open.slice(0, OFFER_COUNT)


## The upgrades the player could take now.
func deal_upgrades() -> Array[PassiveUpgrade]:
	var open: Array[PassiveUpgrade] = []
	for passive in _held:
		var upgrade: PassiveUpgrade = UPGRADES.find(passive.id)
		if upgrade != null and passive.id not in _upgraded:
			open.append(upgrade)
	return open


func take(passive: Passive) -> void:
	_held.append(passive)
	_traits.add(passive.id)
	changed.emit()


func upgrade(chosen: PassiveUpgrade) -> void:
	_upgraded.append(chosen.passive)
	_traits.add(chosen.trait_name)
	changed.emit()


## Puts back passives carried over from the floor below. Their traits are
## carried separately. See PlayerSnapshot.
func restore(held: Array[Passive], upgraded: Array[StringName]) -> void:
	_held = held.duplicate()
	_upgraded = upgraded.duplicate()
	changed.emit()


## Forgets every passive and its trait. For the training menu.
func clear() -> void:
	for passive in _held:
		_traits.remove(passive.id)
		var improved: PassiveUpgrade = UPGRADES.find(passive.id)
		if improved != null and passive.id in _upgraded:
			_traits.remove(improved.trait_name)
	_held.clear()
	_upgraded.clear()
	changed.emit()
