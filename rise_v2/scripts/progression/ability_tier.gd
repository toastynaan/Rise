class_name AbilityTier
extends RefCounted
## The six tiers of abilities and classes. A tier says what something
## does. A rank says how strong its numbers are.
##
## An ability can only rise to its tier's highest rank. There it is
## offered a tier-up card. See Ability and CardDealer.

enum Tier { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY, MYTHIC }

const COUNT: int = 6
const NAMES: Array[String] = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"]
const COLORS: Array[Color] = [Color("9aa0ad"), Color("69c46d"), Color("4f9dff"), Color("b868ff"), Color("ffb52e"), Color("ff4d5e")]
## The highest rank an ability can reach in each tier.
const MAX_RANK: Array[int] = [10, 15, 20, 25, 30, 35]
## The same for an ability merged from two. It starts with both their ranks.
const MERGED_MAX_RANK: Array[int] = [40, 40, 40, 40, 45, 50]
## The highest tier a card can raise an ability to. Mythic takes a class.
const HIGHEST_BY_CARD: int = Tier.LEGENDARY
