class_name Ability
extends Node3D
## Base script for an automatic ability. One node per ability the player
## owns, made by AbilityLoadout as a child of Player/Abilities.
##
## This base runs the cooldown. When it runs out, _activate() is called.
## A new ability extends this script and overrides _activate().
##
## Numbers come from the ability's data file through value(), for example
## value("damage"). See AbilityDefinition.

var definition: AbilityDefinition
var rank: int = 1
var player: PlayerController

var _cooldown_left: float = 0.6


## Called by AbilityLoadout before the node enters the scene.
func setup(ability_definition: AbilityDefinition, owner_player: PlayerController) -> void:
	definition = ability_definition
	player = owner_player
	name = String(ability_definition.id).to_pascal_case()


func set_rank(new_rank: int) -> void:
	rank = clampi(new_rank, 1, definition.get_max_rank())
	_on_rank_changed()


## The number called `key` at the current rank.
func value(key: String, fallback: float = 0.0) -> float:
	return definition.get_value(rank, key, fallback)


## 0 when the ability is about to fire, 1 just after it fired.
func get_cooldown_ratio() -> float:
	var cooldown: float = value("cooldown", 1.0)
	return clampf(_cooldown_left / cooldown, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_cooldown_left -= delta * player.stats.get_cooldown_rate()
	if _cooldown_left > 0.0:
		return
	if _activate():
		_cooldown_left = value("cooldown", 1.0)
	else:
		# Nothing to aim at. Look again shortly.
		_cooldown_left = 0.15


## Override: do the ability's effect. Return false if there was no target.
func _activate() -> bool:
	return false


## Override to react to a rank change, for example to add blades.
func _on_rank_changed() -> void:
	pass


## Shorthand for abilities: a finished hit with the player's bonuses.
func make_hit(kind: HitInfo.Kind, damage: float, force: float) -> HitInfo:
	return player.offense.make_hit(kind, damage, force)


## A radius or size with the player's area bonus.
func scaled_area(size: float) -> float:
	return size * player.stats.get_area_multiplier()
