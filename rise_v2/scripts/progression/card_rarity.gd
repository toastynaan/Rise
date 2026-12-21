class_name CardRarity
extends RefCounted
## How rare a card is. A rarer ability card gives more upgrade steps.
##
## Only ability cards have a rarity above Common. Passives and movement
## skills have nothing to upgrade, so they are always Common.

enum Tier { COMMON, RARE, EPIC, LEGENDARY }

const NAMES: Array[String] = ["Common", "Rare", "Epic", "Legendary"]
const COLORS: Array[Color] = [Color("9aa0ad"), Color("4f9dff"), Color("b868ff"), Color("ffb52e")]
## Upgrade steps one card of each rarity gives. See UpgradeRoll.
const STEPS: Array[int] = [1, 2, 3, 4]
## The chance of each rarity on a level-up card. They add up to 1.
const _CHANCES: Array[float] = [0.72, 0.2, 0.065, 0.015]


## A random rarity that is at least `minimum`. The chances below the
## minimum are dropped and the rest keep their proportions.
static func roll(minimum: Tier) -> Tier:
	var total: float = 0.0
	for tier in range(minimum, _CHANCES.size()):
		total += _CHANCES[tier]
	var pick: float = randf() * total
	for tier in range(minimum, _CHANCES.size()):
		pick -= _CHANCES[tier]
		if pick <= 0.0:
			return tier as Tier
	return minimum
