class_name PlayerParts
extends RefCounted
## Finds the player and its parts for scripts outside the player scene: the
## HUD, the level-up screen, pickups and enemies.
##
## Example:  var health: HealthComponent = PlayerParts.find_health(get_tree())
##
## This is the only script outside the player scene that knows the names of
## the player's child nodes. If you rename one of those nodes, change it
## here. Every function returns null when the scene has no player.

const PLAYER_GROUP: StringName = &"player"


static func find_player(tree: SceneTree) -> PlayerController:
	return tree.get_first_node_in_group(PLAYER_GROUP) as PlayerController


static func find_health(tree: SceneTree) -> HealthComponent:
	return _find_part(tree, "Health") as HealthComponent


static func find_experience(tree: SceneTree) -> Experience:
	return _find_part(tree, "Experience") as Experience


static func find_upgrades(tree: SceneTree) -> UpgradeManager:
	return _find_part(tree, "Upgrades") as UpgradeManager


static func find_synergies(tree: SceneTree) -> SynergyManager:
	return _find_part(tree, "Synergies") as SynergyManager


static func find_evolution(tree: SceneTree) -> EvolutionComponent:
	return _find_part(tree, "Evolution") as EvolutionComponent


static func find_ability(tree: SceneTree) -> PlayerAbility:
	return _find_part(tree, "Ability") as PlayerAbility


static func _find_part(tree: SceneTree, node_name: String) -> Node:
	var player: PlayerController = find_player(tree)
	if player == null:
		return null
	return player.get_node(node_name)
