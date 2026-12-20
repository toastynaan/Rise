class_name UpgradeManager
extends Node
## Tracks which upgrades the player has, and offers new ones.
##
## Add as a child of Player, named "Upgrades", and set `pool`.
##
## The level-up screen asks for choices with get_choices() and reports the
## player's pick with acquire(). This node then runs the upgrade's effects.

signal upgrade_acquired(upgrade: UpgradeDefinition, stacks: int)

@export var pool: UpgradePool

## How many times each upgrade has been taken. Key: the upgrade's id.
var _stacks: Dictionary[StringName, int] = {}

@onready var _player: Node = get_parent()


## How many times the player has taken this upgrade.
func get_stacks(upgrade: UpgradeDefinition) -> int:
	return _stacks.get(upgrade.id, 0)


## False once the upgrade has reached its max_stacks.
func is_eligible(upgrade: UpgradeDefinition) -> bool:
	return get_stacks(upgrade) < upgrade.max_stacks


## Picks up to `count` different upgrades the player can still take, at random.
func get_choices(count: int) -> Array[UpgradeDefinition]:
	var eligible: Array[UpgradeDefinition] = []
	for upgrade: UpgradeDefinition in pool.upgrades:
		if is_eligible(upgrade):
			eligible.append(upgrade)

	eligible.shuffle()
	return eligible.slice(0, count)


func acquire(upgrade: UpgradeDefinition) -> void:
	if not is_eligible(upgrade):
		return

	_stacks[upgrade.id] = get_stacks(upgrade) + 1
	for effect: UpgradeEffect in upgrade.effects:
		effect.apply(_player)
	upgrade_acquired.emit(upgrade, _stacks[upgrade.id])
