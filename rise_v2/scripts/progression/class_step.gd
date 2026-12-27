class_name ClassStep
extends Resource
## What a class gives at one tier: a rule change, and maybe a new name.
## Listed in ClassDefinition.steps.

@export var tier: AbilityTier.Tier = AbilityTier.Tier.COMMON
## The class's name from this tier on. Empty keeps the name before it.
@export var display_name: String = ""
@export var title: String = ""
@export_multiline var text: String = ""
## The trait it turns on. See PlayerTraits.
@export var trait_name: StringName = &""
## True for a rule that runs leave out for now. It may come back as a find.
## Its class name still counts.
@export var is_resting: bool = false
