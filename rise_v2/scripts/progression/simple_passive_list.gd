class_name SimplePassiveList
extends Resource
## Every simple passive in the game, in one file. See SimplePassive.

@export var passives: Array[SimplePassive] = []


func find(id: StringName) -> SimplePassive:
	for passive in passives:
		if passive.id == id:
			return passive
	return null
