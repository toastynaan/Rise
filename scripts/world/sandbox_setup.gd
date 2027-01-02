extends Node
## Gives the player a ready-made build in the sandbox arena, so abilities
## can be tried without playing a run.
##
## Add anywhere in a sandbox level. Not used on a real floor, where the
## core and level-up cards give abilities.

## Press T in the arena to change the build. See TrainingMenu.

## Ability ids from resources/abilities/, and the tier each starts at.
@export var abilities: Array[StringName] = [&"severing_slash", &"force_push", &"raise_warrior"]
@export var tier: AbilityTier.Tier = AbilityTier.Tier.UNCOMMON
@export var class_id: StringName = &"severer"


func _ready() -> void:
	_give.call_deferred()


func _give() -> void:
	var player: PlayerController = PlayerController.find(self)
	if player == null:
		return
	for id in abilities:
		TrainingBuild.set_ability(player, id, tier)
	TrainingBuild.set_class(player, class_id, AbilityTier.Tier.COMMON)
