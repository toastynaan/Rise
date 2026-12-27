class_name SimplePassive
extends Resource
## One passive a class can give: a plain boost, always positive. The player
## holds it once and can upgrade it once. See PlayerPassives.
##
## All of them are listed in resources/classes/simple_passives.tres. A class
## names the three it offers in ClassDefinition.passives.

@export var id: StringName = &""
@export var title: String = ""
## What it gives, for example "+1% hit damage per level".
@export var text: String = ""
@export var upgraded_text: String = ""
@export var bonus: PlayerStats.Bonus = PlayerStats.Bonus.HIT_DAMAGE
## How much, in the unit of the bonus. See PlayerStats.Bonus.
@export var amount: float = 0.0
@export var upgraded_amount: float = 0.0
## True when the amount counts once for every level of the player.
@export var is_per_level: bool = true
## The lowest rarity of a class that offers it.
@export var lowest_tier: AbilityTier.Tier = AbilityTier.Tier.COMMON


func get_amount(level: int, is_upgraded: bool) -> float:
	var result: float = amount
	if is_upgraded:
		result = upgraded_amount
	if is_per_level:
		result *= level
	return result


func get_text(is_upgraded: bool) -> String:
	if is_upgraded:
		return upgraded_text
	return text
