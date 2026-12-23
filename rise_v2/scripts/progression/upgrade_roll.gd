class_name UpgradeRoll
extends RefCounted
## Decides which number an upgrade card raises.
##
## A card gives one rank: one step of one upgrade. An upgrade that is
## full is never picked.


## Stat name to steps added. `steps` is what the ability holds now. Empty
## when the ability has nothing left to raise.
static func roll(definition: AbilityDefinition, steps: Dictionary) -> Dictionary:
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
	if last.is_empty():
		return {}
	return {last: 1}

