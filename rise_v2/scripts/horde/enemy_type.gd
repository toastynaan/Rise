class_name EnemyType
extends Resource
## Tunable data for one kind of swarm enemy.
##
## Make one .tres file per enemy in resources/enemies/ and add it to the
## `enemy_types` list on the Horde node. The position in that list is the
## enemy's type id.

@export var display_name: String = "Enemy"
@export var max_health: float = 10.0
## Walking speed in m/s.
@export var speed: float = 4.2
## How much room the enemy takes in the crowd, in meters.
@export var radius: float = 0.35
## Size of the body. 1 is a Crawler.
@export var body_scale: float = 1.0
## Damage to the player per touch.
@export var contact_damage: float = 6.0
## How far hits push this enemy. 1 is normal, 0.5 is half.
@export var knockback_scale: float = 1.0
@export var tint: Color = Color(0.55, 0.5, 0.6)
## Experience dropped on death.
@export var xp_value: int = 1
## Heavy enemies can only be picked up by strong telekinesis.
@export var is_heavy: bool = false
