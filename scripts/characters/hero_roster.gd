class_name HeroRoster
extends Resource
## Every character the player can choose, in the order of the character screen.
## The first one is played until another is chosen.

@export var heroes: Array[Hero] = []


func find(id: StringName) -> Hero:
	for hero in heroes:
		if hero.id == id:
			return hero
	return null
