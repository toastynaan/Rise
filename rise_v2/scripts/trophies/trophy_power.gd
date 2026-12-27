class_name TrophyPower
extends Node
## Base script for a trophy that does something by itself. PlayerTrophies
## makes one node for each kind and names it after the trophy's id.
##
## What a trophy does never sets off another one. So its hits are side
## effects, it deals them through strike(), and it leaves out deaths for
## which is_from_trophy() is true.

var player: PlayerController
## How many of this trophy the player has.
var count: int = 0


func set_count(new_count: int) -> void:
	count = new_count
	_on_count_changed()


## Override to react to one more of them.
func _on_count_changed() -> void:
	pass


## A blunt hit that grows with the player's level and hit damage.
func make_hit(base: float, per_level: float, force: float) -> HitInfo:
	var damage: float = base + per_level * player.experience.level
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, damage, force, Schools.School.FORCE)
	hit.source = StringName(name)
	hit.is_secondary = true
	return hit


## Runs `action`, which deals damage, with Giant's Knuckle switched off.
func strike(action: Callable) -> void:
	var bonus: HitBonus = HordeSim.find(player).hit_bonus
	bonus.is_giant_off = true
	action.call()
	bonus.is_giant_off = false


static func is_from_trophy(death: DeathInfo) -> bool:
	return PlayerTrophies.get_pool().find(death.source) != null
