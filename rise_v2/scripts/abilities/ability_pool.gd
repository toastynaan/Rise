class_name AbilityPool
extends Resource
## Every ability, passive and skill in the game. Cards are dealt from here.
##
## The single pool file is resources/abilities/ability_pool.tres.

@export var abilities: Array[AbilityDefinition] = []


func find(id: StringName) -> AbilityDefinition:
	for definition in abilities:
		if definition.id == id:
			return definition
	return null


## The manual class skill of a school, or null if it has none yet.
func get_manual_skill(school: int) -> AbilityDefinition:
	for definition in abilities:
		if definition.kind == AbilityDefinition.Kind.MANUAL and definition.school == school:
			return definition
	return null
