class_name FrostRules
extends BladeRules
## Runs the Frost passives and class steps.
##
## Add as a child of Player, named "FrostRules". It expects a sibling named
## "Traits". A trait listed in FROST_RULES has a script that lives here as
## a child node while the player has it.
##
## Traits that change how ice behaves are passed on to IceRules:
##   one_block      a hit on one Frozen enemy is felt by those beside it
##   archon_of_ice  One Block also takes in Brittle enemies
##   preserved      other states wait while an enemy is iced
##
## Handled elsewhere: shatter in StatusTraits, frozen_domain in
## absolute_zero.gd, iceberg in ice_ram.gd, scattered in breaker.gd, and
## head_on in downhill.gd.

const FROST_RULES: Dictionary = {
	&"black_ice": preload("res://scripts/classes/frost/black_ice.gd"),
	&"cold_skin": preload("res://scripts/classes/frost/cold_skin.gd"),
	&"glass_floor": preload("res://scripts/classes/frost/glass_floor.gd"),
	&"winters_dominion": preload("res://scripts/classes/frost/winters_dominion.gd"),
	&"breaker": preload("res://scripts/classes/frost/breaker.gd"),
	&"downhill": preload("res://scripts/classes/frost/downhill.gd"),
	&"moving_glacier": preload("res://scripts/classes/frost/moving_glacier.gd"),
	&"cold_steel": preload("res://scripts/abilities/cold_steel/cold_steel_rule.gd"),
	&"frozen_legion": preload("res://scripts/abilities/frozen_legion/frozen_legion_rule.gd"),
	&"red_ice": preload("res://scripts/abilities/red_ice/red_ice_rule.gd"),
	&"glacial_cataclysm": preload("res://scripts/abilities/glacial_cataclysm/glacial_cataclysm_rule.gd"),
	&"frozen_dimension": preload("res://scripts/abilities/frozen_dimension/frozen_dimension_rule.gd"),
	&"spirit_of_winter": preload("res://scripts/abilities/spirit_of_winter/spirit_of_winter_rule.gd"),
	&"white_crane": preload("res://scripts/abilities/white_crane/white_crane_rule.gd"),
	&"hollow_ice": preload("res://scripts/abilities/hollow_ice/hollow_ice_rule.gd"),
}

## The share of a hit that the rest of its block feels.
@export var block_share: float = 0.34
## How much longer an enemy with another school's state stays Frozen, once
## Preserved is upgraded.
@export var better_kept_freeze: float = 1.5


func _get_rules() -> Dictionary:
	return FROST_RULES


func _physics_process(_delta: float) -> void:
	var ice: IceRules = IceRules.find(self)
	if ice == null:
		return
	ice.block_share = block_share if _traits.has(&"one_block") else 0.0
	ice.block_takes_brittle = _traits.has(&"archon_of_ice")
	ice.preserves = _traits.has(&"preserved")
	ice.kept_freeze = PlayerPassives.UPGRADES.grade(_traits, &"preserved", 1.0, better_kept_freeze)
