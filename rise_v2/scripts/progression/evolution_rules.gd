class_name EvolutionRules
extends RefCounted
## When the player's class evolves, how far it climbs, and what counts as
## a strong build. This script holds the numbers. PlayerClasses asks it,
## and decides which classes to offer.
##
## There are five evolutions, one at each level in LEVELS. Each moves the
## class up one rarity. A strong build moves it up two, but never past the
## evolution's ceiling. So a good start is always at the ceiling, and a bad
## start needs one strong build on the way to reach Mythic.
##
## Cards decide how rare the offers are. They never decide whether there
## is an offer.

## The rarity of a player with no class yet.
const NO_CLASS: int = -1
const LEVELS: Array[int] = [10, 25, 50, 100, 150]
const CEILINGS: Array[int] = [
	AbilityTier.Tier.UNCOMMON,
	AbilityTier.Tier.RARE,
	AbilityTier.Tier.EPIC,
	AbilityTier.Tier.LEGENDARY,
	AbilityTier.Tier.MYTHIC,
]

## How many passives a class of each rarity holds, and how many of them
## are upgraded. Change these two lists to try more passives.
const PASSIVE_COUNTS: Array[int] = [1, 2, 3, 3, 3, 3]
const UPGRADE_COUNTS: Array[int] = [0, 0, 0, 1, 2, 3]

## A strong build at the first evolution: cards in one school.
const FIRST_CARDS: int = 6
## At the second: cards in each of two schools, or in a single one.
const PAIR_CARDS: int = 10
const SINGLE_CARDS: int = 17
## From the third on: the share of all cards that is in the class's schools.
const STRONG_SHARE: float = 0.8
## The same for a class of one school.
const SINGLE_SHARE: float = 0.55


## True when the player has reached an evolution they have not taken.
## `taken` is how many they have taken so far.
static func is_due(level: int, taken: int) -> bool:
	return taken < LEVELS.size() and level >= LEVELS[taken]


## The rarity the next evolution leads to.
static func get_next_tier(taken: int, tier: int, is_strong_build: bool) -> int:
	var climb: int = 1
	if is_strong_build:
		climb = 2
	return mini(tier + climb, CEILINGS[taken])


## `cards` maps a school to the cards spent on it. `schools` are the
## schools of the player's class. A class of no school is judged by the
## player's two best schools.
static func is_strong(taken: int, cards: Dictionary, schools: Array) -> bool:
	var ranked: Array = rank_schools(cards)
	if ranked.is_empty():
		return false
	var best: int = cards[ranked[0]]
	if taken == 0:
		return best >= FIRST_CARDS
	if taken == 1:
		var has_pair: bool = ranked.size() > 1 and cards[ranked[1]] >= PAIR_CARDS
		return has_pair or best >= SINGLE_CARDS
	var judged: Array = schools
	if judged.is_empty():
		judged = ranked.slice(0, 2)
	if judged.size() == 1:
		return get_share(cards, judged) >= SINGLE_SHARE
	return get_share(cards, judged) >= STRONG_SHARE


## The share of all cards that was spent on `schools`, from 0 to 1.
static func get_share(cards: Dictionary, schools: Array) -> float:
	var total: int = 0
	var inside: int = 0
	for school: int in cards:
		total += cards[school]
		if school in schools:
			inside += cards[school]
	if total == 0:
		return 0.0
	return float(inside) / total


## The schools the player holds cards from, most cards first.
static func rank_schools(cards: Dictionary) -> Array:
	var ranked: Array = cards.keys().filter(func(school: int) -> bool: return cards[school] > 0)
	ranked.sort_custom(func(a: int, b: int) -> bool: return cards[a] > cards[b])
	return ranked
