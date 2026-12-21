class_name UpgradeRoll
extends RefCounted
## Decides what one upgrade card for an ability raises.
##
## A card has a number of steps to give, set by its rarity. With one step
## it raises one upgrade. With more it raises two, sharing the steps
## between them. An upgrade that is full is never picked.

const _MAX_STATS: int = 2


## Stat name to steps added. `steps` is what the ability holds now. Empty
## when the ability has nothing left to raise.
static func roll(definition: AbilityDefinition, steps: Dictionary, budget: int) -> Dictionary:
	var room: Dictionary = {}
	for upgrade in definition.upgrades:
		var left: int = upgrade.max_steps - int(steps.get(upgrade.stat, 0))
		if left > 0:
			room[upgrade.stat] = left
	var rolls: Dictionary = {}
	var picked: Array[String] = []
	var turn: int = 0
	for n in budget:
		if room.is_empty():
			break
		# Open a new upgrade while the card may still hold another one.
		# After that, share the remaining steps between the picked ones.
		var stat: String = ""
		if picked.size() < mini(_MAX_STATS, budget):
			stat = _pick(definition, room, picked)
		if stat.is_empty():
			var open: Array[String] = picked.filter(func(name: String) -> bool: return room.has(name))
			if open.is_empty():
				stat = _pick(definition, room, picked)
			else:
				stat = open[turn % open.size()]
				turn += 1
		if stat.is_empty():
			break
		if stat not in picked:
			picked.append(stat)
		rolls[stat] = int(rolls.get(stat, 0)) + 1
		room[stat] -= 1
		if room[stat] <= 0:
			room.erase(stat)
	return rolls


## A weighted random upgrade that has room and is not in `taken`.
static func _pick(definition: AbilityDefinition, room: Dictionary, taken: Array[String]) -> String:
	var total: float = 0.0
	for upgrade in definition.upgrades:
		if room.has(upgrade.stat) and upgrade.stat not in taken:
			total += upgrade.weight
	var pick: float = randf() * total
	var last: String = ""
	for upgrade in definition.upgrades:
		if not room.has(upgrade.stat) or upgrade.stat in taken:
			continue
		last = upgrade.stat
		pick -= upgrade.weight
		if pick <= 0.0:
			return last
	return last
