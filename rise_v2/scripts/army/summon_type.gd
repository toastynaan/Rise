class_name SummonType
extends EnemyType
## The data for one kind of summon, for example the skeleton warrior.
##
## It reuses EnemyType's fields: `max_health`, `speed`, `radius`,
## `body_scale` and `tint` mean the same. `contact_damage` is the damage
## of one attack.
##
## Make one .tres file per summon in resources/summons/ and list it in the
## Army scene. The position in that list is the summon's unit id (see
## ArmySim.Unit).

enum Attack {
	## Hits a small area right in front of the summon.
	MELEE,
	## Hits a small area at the target from a distance. Never walks up to it.
	RANGED,
	## Hits everything around the summon and knocks it back.
	SLAM,
}

@export var attack: Attack = Attack.MELEE
## How close a target must be before the summon attacks, in meters.
@export var attack_range: float = 1.5
## Seconds between attacks.
@export var attack_interval: float = 0.7
## Everything within this distance of the attack point is hit.
@export var hit_radius: float = 1.1
@export var hit_force: float = 3.0
## How far from the player the summon waits when it has nothing to fight.
@export var home_radius: float = 4.0
