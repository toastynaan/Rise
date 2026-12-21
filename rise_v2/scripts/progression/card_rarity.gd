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


## A random rarity that is at least `minimum`. `chances` holds the chance
## of each rarity and comes from the floor's plan: deeper floors deal
## rarer cards. The chances below the minimum are dropped and the rest
## keep their proportions.
static func roll(minimum: Tier, chances: PackedFloat32Array) -> Tier:
	var total: float = 0.0
	for tier in range(minimum, chances.size()):
		total += chances[tier]
	var pick: float = randf() * total
	for tier in range(minimum, chances.size()):
		pick -= chances[tier]
		if pick <= 0.0 and chances[tier] > 0.0:
			return tier as Tier
	return minimum
