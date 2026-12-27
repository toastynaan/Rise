class_name TrophyList
extends Resource
## Every trophy in the game, in one file. See TrophyDefinition.

@export var trophies: Array[TrophyDefinition] = []


func find(id: StringName) -> TrophyDefinition:
	for trophy in trophies:
		if trophy.id == id:
			return trophy
	return null


func get_all_of(rarity: int) -> Array[TrophyDefinition]:
	return trophies.filter(func(trophy: TrophyDefinition) -> bool: return trophy.rarity == rarity)
