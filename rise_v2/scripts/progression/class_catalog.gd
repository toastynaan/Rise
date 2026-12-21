class_name ClassCatalog
extends Resource
## Every class in the game. The single catalog file is
## resources/classes/class_catalog.tres.

@export var classes: Array[ClassDefinition] = []


func find(id: StringName) -> ClassDefinition:
	for definition in classes:
		if definition.id == id:
			return definition
	return null
