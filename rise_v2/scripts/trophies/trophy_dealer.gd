class_name TrophyDealer
extends RefCounted
## Decides which trophies a chest shows: different ones, each of a rarity
## rolled on its own. With luck a trophy is one rarity higher.

const RARITIES: Array[int] = [AbilityTier.Tier.COMMON, AbilityTier.Tier.RARE, AbilityTier.Tier.EPIC, AbilityTier.Tier.LEGENDARY]
## How likely each of them is, in the same order.
const _WEIGHTS: Array[float] = [70.0, 21.0, 7.0, 2.0]


## `closed` are trophies that are never shown, because they would give nothing.
static func deal(pool: TrophyList, count: int, luck_chance: float, closed: Array[TrophyDefinition] = []) -> Array[TrophyDefinition]:
	var result: Array[TrophyDefinition] = []
	for n in mini(count, pool.trophies.size() - closed.size()):
		result.append(_pick(pool, _roll_step(luck_chance), result + closed))
	return result


## A place in RARITIES.
static func _roll_step(luck_chance: float) -> int:
	var step: int = 0
	var roll: float = randf() * (_WEIGHTS[0] + _WEIGHTS[1] + _WEIGHTS[2] + _WEIGHTS[3])
	while step < RARITIES.size() - 1 and roll >= _WEIGHTS[step]:
		roll -= _WEIGHTS[step]
		step += 1
	if randf() < luck_chance:
		step += 1
	return mini(step, RARITIES.size() - 1)


## One that is not in `left_out`, such as those on the table already. When
## every trophy of the rarity is, it comes from the next one down.
static func _pick(pool: TrophyList, step: int, left_out: Array[TrophyDefinition]) -> TrophyDefinition:
	for lower in range(step, -1, -1):
		var open: Array[TrophyDefinition] = pool.get_all_of(RARITIES[lower])
		open = open.filter(func(trophy: TrophyDefinition) -> bool: return trophy not in left_out)
		if not open.is_empty():
			return open.pick_random()
	return null
