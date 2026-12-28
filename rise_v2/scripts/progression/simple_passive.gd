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
## How much, in the unit of the bonus. See PlayerStats.Bonus. It gives the
## fixed amount, and the other one once for every level of the player. Most
## passives have only one of the two.
@export var amount: float = 0.0
@export var amount_per_level: float = 0.0
@export var upgraded_amount: float = 0.0
@export var upgraded_amount_per_level: float = 0.0
## The lowest rarity of a class that offers it.
@export var lowest_tier: AbilityTier.Tier = AbilityTier.Tier.COMMON


func get_amount(level: int, is_upgraded: bool) -> float:
	if is_upgraded:
		return upgraded_amount + upgraded_amount_per_level * level
	return amount + amount_per_level * level


func get_text(is_upgraded: bool) -> String:
	if is_upgraded:
		return upgraded_text
	return text
