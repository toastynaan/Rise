class_name EnemyRoster
extends Resource
## The list of types a swarm can hold. A type's place in the list is its
## type id, the number stored for every enemy.
##
## There are two roster files:
##   resources/enemies/enemy_roster.tres    the swarm (HordeSim)
##   resources/summons/summon_roster.tres   the summon army (ArmySim). Its
##                                          order matches ArmySim.Unit.
##
## To add an enemy type, make its EnemyType file and add it to the end of
## the roster. Every level picks it up, because every level reads this file.

@export var types: Array[EnemyType] = []
