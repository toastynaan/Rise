class_name UpgradeRoll
extends RefCounted
## Decides which number an upgrade card raises.
##
## A rank is one step of one upgrade. An upgrade that is full is never picked.


## Stat name to steps added, for `ranks` ranks. `steps` is what the ability
## holds now. Empty when the ability has nothing left to raise.
static func roll(definition: AbilityDefinition, steps: Dictionary, ranks: int = 1) -> Dictionary:
	var taken: Dictionary = steps.duplicate()
	var result: Dictionary = {}
	for n in ranks:
		var stat: String = _roll_one(definition, taken)
		if stat.is_empty():
			break
		taken[stat] = int(taken.get(stat, 0)) + 1
		result[stat] = int(result.get(stat, 0)) + 1
	return result


## The name of the upgrade the next rank raises, or an empty text.
static func _roll_one(definition: AbilityDefinition, steps: Dictionary) -> String:
	var total: float = 0.0
	var rank: int = 1
	for stat: String in steps:
		rank += int(steps[stat])
	for upgrade in definition.upgrades:
		if upgrade.has_room(int(steps.get(upgrade.stat, 0)), rank):
			total += upgrade.weight
	var pick: float = randf() * total
	var last: String = ""
	for upgrade in definition.upgrades:
		if not upgrade.has_room(int(steps.get(upgrade.stat, 0)), rank):
			continue
		last = upgrade.stat
		pick -= upgrade.weight
		if pick <= 0.0:
			break
	return last

