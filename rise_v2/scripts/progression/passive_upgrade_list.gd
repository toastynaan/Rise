class_name PassiveUpgradeList
extends Resource
## Every passive upgrade in the game. The single file is
## resources/classes/passive_upgrades.tres.

@export var upgrades: Array[PassiveUpgrade] = []


func find(passive: StringName) -> PassiveUpgrade:
	for upgrade in upgrades:
		if upgrade.passive == passive:
			return upgrade
	return null


## The trait that upgrades a passive. Empty when it has no upgrade.
func get_trait(passive: StringName) -> StringName:
	var upgrade: PassiveUpgrade = find(passive)
	if upgrade == null:
		return &""
	return upgrade.trait_name


## A number of a passive: `better` once the player has upgraded it, `base`
## before that. For passives that have no TraitRule of their own.
func grade(traits: PlayerTraits, passive: StringName, base: float, better: float) -> float:
	if traits.has(get_trait(passive)):
		return better
	return base


## True when `trait_name` is what some upgrade turns on. A class step with
## such a trait is an upgrade the player picks, not a gift of the tier.
func has_trait(trait_name: StringName) -> bool:
	for upgrade in upgrades:
		if upgrade.trait_name == trait_name:
			return true
	return false
