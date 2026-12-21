class_name WaveDefinition
extends Resource
## One wave of enemies: a list of groups that all appear together.
##
## Each wave is a .tres file in resources/waves/. A WaveSpawner plays the
## waves in its `waves` list in order.

@export var groups: Array[WaveGroup] = []


func get_enemy_count() -> int:
	var total: int = 0
	for group: WaveGroup in groups:
		total += group.count
	return total
