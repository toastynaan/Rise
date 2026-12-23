class_name FallenVerdict
extends RefCounted
## Retribution with the Deathwatch Fusion. A hammer also falls for each summon
## that fell since last time, on the enemy nearest its grave. The usual limit
## on hammers holds for all of them together. Used by retribution.gd.

const _REACH: float = 9.0
const _MOST_KEPT: int = 12

## Where summons fell since the last time.
var _places: PackedVector3Array = PackedVector3Array()
var _army: ArmySim


## Call it every tick.
func watch(ability: Ability) -> void:
	if _army == null:
		_army = ArmySim.find(ability)
		if _army != null:
			_army.fell.connect(_on_fell)


## Drops up to `room` hammers with `drop`, the ability's own function. Returns
## how many fell.
func strike(ability: Ability, drop: Callable, room: int) -> int:
	var count: int = 0
	for place in _places:
		if count >= room:
			break
		var foe: Foe = LightningTargets.nearest(ability, place, _REACH)
		if foe == null:
			continue
		var one: AegisHammers.Drop = drop.call(foe, ability.value("damage"), count, 1.0, ability.value("width", 1.0))
		one.delay += 0.06
		GraveFlash.spawn(Level.of(ability), place, 1.4, 0.5)
		AegisFx.streak(ability, place, foe.get_position())
		count += 1
	_places.clear()
	return count


func _on_fell(summon: Summon, _grave: Grave) -> void:
	if _places.size() < _MOST_KEPT:
		_places.append(summon.position)
