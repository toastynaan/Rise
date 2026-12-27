class_name StatFormulas
extends RefCounted
## The formulas behind the numbers of a build, all in one place. The
## design is in Rise_Prototype_Spec/11_BUILD_SYSTEM.md.
##
## One rule holds for all of them: bonuses of the same kind add up, and
## different kinds multiply each other. PlayerStats does the adding, so a
## function here takes the finished sum. A bonus of 0.5 is +50%.
##
## Evasion, armor and luck are points. They never run dry and never reach
## 100%.

## Points of evasion or armor that halve the damage that gets through.
const HALF_POINT: float = 100.0
## The luck everyone has before any bonus.
const BASE_LUCK: float = 10.0


## What damage, duration, attack speed or experience is multiplied by.
## `grade` is how well a move uses the bonus: 1 is all of it.
static func get_scale(bonus: float, grade: float = 1.0) -> float:
	return maxf(1.0 + bonus * grade, 0.0)


## What every length is multiplied by. Size raises the area, so +100%
## covers twice the ground and is 1.4 times as wide.
static func get_length_scale(size_bonus: float) -> float:
	return sqrt(maxf(1.0 + size_bonus, 0.0))


## The chance to dodge a blow. 25 points are 20%, 100 are 50%.
static func get_evade_chance(evasion: float) -> float:
	var points: float = maxf(evasion, 0.0)
	return points / (points + HALF_POINT)


## What damage taken is multiplied by. 100 points of armor halve it.
static func get_armor_scale(armor: float) -> float:
	return HALF_POINT / (HALF_POINT + maxf(armor, 0.0))


## The chance that a card or a find is better than usual. No luck is 9%,
## 90 points are 50%.
static func get_luck_chance(luck: float) -> float:
	var points: float = BASE_LUCK + maxf(luck, 0.0)
	return points / (points + HALF_POINT)
