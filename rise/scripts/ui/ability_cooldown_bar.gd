class_name AbilityCooldownBar
extends ProgressBar
## HUD bar that shows when the player's ability is ready.
##
## Attach to a ProgressBar. It reads the player's Ability node, found
## through PlayerParts. The bar is full when the ability is ready and
## refills during the cooldown.

var _ability: PlayerAbility


func _ready() -> void:
	min_value = 0.0
	max_value = 1.0
	_ability = PlayerParts.find_ability(get_tree())


func _process(_delta: float) -> void:
	if _ability != null:
		value = 1.0 - _ability.get_cooldown_ratio()
