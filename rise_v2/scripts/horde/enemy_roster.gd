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
##
## The swarm's roster, by type id. Each floor has its own four types, a
## step above the last floor's:
##            basic        heavy          pack        elite
##   floor 1  0 Goblin     1 Brute        2 Lurker    3 Volatile
##   floor 2  4 Ghoul      5 Ravager      6 Stalker   7 Blight
##   floor 3  8 Revenant   9 Juggernaut  10 Reaver   11 Pyre
## The Goblin's file is still crawler.tres, because many tests ask for it.
## Which of them a floor's swarm holds is set in its FloorPlan.

@export var types: Array[EnemyType] = []
