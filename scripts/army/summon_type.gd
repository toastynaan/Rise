class_name SummonType
extends EnemyType
## The data for one kind of summon, for example the skeleton warrior.
##
## It reuses EnemyType's fields: `max_health`, `speed`, `radius`,
## `body_scale` and `tint` mean the same. `contact_damage` is the damage
## of one attack.
##
## Make one .tres file per summon in resources/summons/ and list it in the
## roster there, in the order of ArmySim.Kind.

enum Attack {
	## Hits a small area right in front of the summon.
	MELEE,
	## Shoots an arrow. Never walks up to its target.
	RANGED,
	## Hits everything around the summon and throws it back.
	SLAM,
	## Does not attack by itself. An ability makes it strike.
	NONE,
	## Stays back like an archer and makes the movement. Whoever listens to
	## ArmySim.struck does the rest. See Ossian.
	SPELL,
}

@export var look: SummonLooks.Look = SummonLooks.Look.SKELETON
@export var attack: Attack = Attack.MELEE
## True for a bladed weapon: its hits cut, so they take limbs.
@export var cuts: bool = false
## How close a target must be before the summon attacks, in meters.
@export var attack_range: float = 1.5
## Seconds between attacks.
@export var attack_interval: float = 0.7
## Seconds from raising the weapon to the blow.
@export var wind_up: float = 0.16
## Seconds the movement goes on after the blow. The picture of a strike has its blow
## in the middle, so a slow one needs about as much as its `wind_up`.
@export var follow_through: float = 0.2
## Everything within this distance of the attack point is hit.
@export var hit_radius: float = 1.1
@export var hit_force: float = 3.0
## How far from the player the summon waits when it has nothing to fight.
@export var home_radius: float = 4.0
## How many enemies it can hold at once. See ArmyGrapple.
@export var grip: int = 0


## How long a whole strike lasts, in seconds.
func get_strike_time() -> float:
	return wind_up + follow_through


## True for one that shoots and never walks up to its target.
func stays_back() -> bool:
	return attack == Attack.RANGED or attack == Attack.SPELL
