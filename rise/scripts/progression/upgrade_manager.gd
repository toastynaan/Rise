class_name UpgradeManager
extends Node
## Tracks which upgrades the player has, and offers new ones.
##
## Add as a child of Player, named "Upgrades", and set `pool`.
##
## The level-up screen asks for choices with get_choices() and reports the
## player's pick with acquire(). This node then runs the upgrade's effects.
## It also counts the build's tags, which synergies are based on.

signal upgrade_acquired(upgrade: UpgradeDefinition, stacks: int)

@export var pool: UpgradePool
## How likely each rarity is to be offered, in the order of
## UpgradeDefinition.Rarity. A higher number is offered more often.
@export var rarity_weights: Array[float] = [100.0, 60.0, 30.0, 12.0, 4.0]

## The upgrades the player has, in the order they were first taken.
var _owned: Array[UpgradeDefinition] = []
## How many times each upgrade has been taken. Key: the upgrade's id.
var _stacks: Dictionary[StringName, int] = {}

@onready var _player: Node = get_parent()


func get_owned_upgrades() -> Array[UpgradeDefinition]:
	return _owned


## How many times the player has taken this upgrade.
func get_stacks(upgrade: UpgradeDefinition) -> int:
	return _stacks.get(upgrade.id, 0)


## How many upgrades with this tag the build has. Each stack counts.
func get_tag_count(tag: StringName) -> int:
	var count: int = 0
	for upgrade: UpgradeDefinition in _owned:
		if upgrade.tags.has(tag):
			count += get_stacks(upgrade)
	return count


## Every tag in the build with its count. Example: { "martial": 3 }.
func get_tag_counts() -> Dictionary[StringName, int]:
	var counts: Dictionary[StringName, int] = {}
	for upgrade: UpgradeDefinition in _owned:
		for tag: StringName in upgrade.tags:
			counts[tag] = counts.get(tag, 0) + get_stacks(upgrade)
	return counts


## True when the build has at least the given count of every tag listed.
## Synergies and evolutions use this for their requirements.
## Example: has_tags({ "martial": 2, "blood": 2 }).
func has_tags(required: Dictionary[StringName, int]) -> bool:
	for tag: StringName in required:
		if get_tag_count(tag) < required[tag]:
			return false
	return true


## True when the player may take this upgrade now: it is below max_stacks
## and the player owns every upgrade it requires.
func is_eligible(upgrade: UpgradeDefinition) -> bool:
	if get_stacks(upgrade) >= upgrade.max_stacks:
		return false
	for required_id: StringName in upgrade.required_upgrade_ids:
		if _stacks.get(required_id, 0) == 0:
			return false
	return true


## Picks up to `count` different upgrades the player can take now. The pick
## is random, and rarer upgrades come up less often (see rarity_weights).
func get_choices(count: int) -> Array[UpgradeDefinition]:
	var eligible: Array[UpgradeDefinition] = []
	for upgrade: UpgradeDefinition in pool.upgrades:
		if is_eligible(upgrade):
			eligible.append(upgrade)

	var choices: Array[UpgradeDefinition] = []
	while choices.size() < count and not eligible.is_empty():
		var pick: UpgradeDefinition = _pick_by_rarity(eligible)
		eligible.erase(pick)
		choices.append(pick)
	return choices


func acquire(upgrade: UpgradeDefinition) -> void:
	if not is_eligible(upgrade):
		return

	if not _owned.has(upgrade):
		_owned.append(upgrade)
	_stacks[upgrade.id] = get_stacks(upgrade) + 1
	for effect: UpgradeEffect in upgrade.effects:
		effect.apply(_player)
	upgrade_acquired.emit(upgrade, _stacks[upgrade.id])


## Picks one upgrade at random. An upgrade's chance is its rarity's weight.
func _pick_by_rarity(options: Array[UpgradeDefinition]) -> UpgradeDefinition:
	var total_weight: float = 0.0
	for upgrade: UpgradeDefinition in options:
		total_weight += rarity_weights[upgrade.rarity]

	var roll: float = randf() * total_weight
	for upgrade: UpgradeDefinition in options:
		roll -= rarity_weights[upgrade.rarity]
		if roll <= 0.0:
			return upgrade
	return options.back()
