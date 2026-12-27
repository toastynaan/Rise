class_name TrophyDefinition
extends Resource
## One kind of trophy: a find that stacks without limit. All of them are
## listed in resources/trophies/trophies.tres.
##
## Most add to one bonus of PlayerStats. A trophy with a `power` does
## something by itself instead. See TrophyPower.

@export var id: StringName = &""
@export var title: String = ""
## What each one gives, for example "+10% hit damage".
@export var text: String = ""
## Common, Rare, Epic or Legendary. See TrophyDealer.
@export var rarity: AbilityTier.Tier = AbilityTier.Tier.COMMON
@export var bonus: PlayerStats.Bonus = PlayerStats.Bonus.HIT_DAMAGE
## What each one adds, in the unit of the bonus. 0 for one with a power.
@export var amount: float = 0.0
## The script of what it does by itself. It extends TrophyPower.
@export var power: Script
