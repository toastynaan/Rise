class_name EnemyType
extends Resource
## Tunable data for one kind of swarm enemy.
##
## Make one .tres file per enemy in resources/enemies/ and add it to the
## roster (see EnemyRoster). The position in that list is the
## enemy's type id.

@export var display_name: String = "Enemy"
@export var max_health: float = 10.0
## Walking speed in m/s.
@export var speed: float = 4.2
## How much room the enemy takes in the crowd, in meters.
@export var radius: float = 0.35
## Size of the body. 1 is the mannequin, 1.82 m tall.
@export var body_scale: float = 1.0
## The shape of the body and how it moves. Empty is the mannequin.
@export var body: BodyKind
## The sounds it makes. Empty is silent. See HordeVoices.
@export var voice: EnemyVoice
## Damage to the player per touch.
@export var contact_damage: float = 6.0
## How far hits push this enemy. 1 is normal, 0.5 is half.
@export var knockback_scale: float = 1.0
## The colour of the mannequin. A body of its own is painted already: keep
## this near white there.
@export var tint: Color = Color(0.55, 0.5, 0.6)
## Experience dropped on death.
@export var xp_value: int = 1
## Heavy enemies can only be picked up by strong telekinesis.
@export var is_heavy: bool = false

## What it does besides walking up and striking. See HordeTricks (LUNGE and
## BLINK) and HordeShots (the others).
##   LUNGE  crouches, then leaps in a straight line
##   BLINK  vanishes and stands beside the player
##   LOB    stops and throws something that takes a while to land
##   BOLT   stops, shows a line and shoots along it
##   RISE   stops and lets the ground under the player break open
##   RAISE  stops and wakes others of the type `raises`
enum Trick { NONE, LUNGE, BLINK, LOB, BOLT, RISE, RAISE }
## What lies there after it exploded.
enum Remains { NOTHING, SHARDS, FIRE, LAVA, STAR }

@export_group("Trick")
@export var trick: Trick = Trick.NONE
## From this far it starts. The kinds that stop, stop here.
@export var trick_range: float = 0.0
## Seconds between two tricks, and of warning before each.
@export var trick_gap: float = 3.0
@export var trick_windup: float = 0.6
## Before the floor's own strength is added. See FloorPlan.boss_damage.
@export var trick_damage: float = 8.0
@export var trick_radius: float = 1.6
## How many it throws at once, or raises.
@export var trick_count: int = 1
## What it looks like. See GroundSpikes.LOOKS.
@export var trick_look: StringName = &"stone"
## Seconds the ground burns where it landed.
@export var trick_burns: float = 0.0
@export var raises: int = -1

@export_group("Shield")
## The health of what it holds in front of itself. Its body needs a "shield".
@export var shield_health: float = 0.0
## How much faster it runs without it.
@export var bare_pace: float = 1.5

@export_group("Death")
## If above 0, the enemy's death marks a circle this wide that explodes a
## moment later. It hurts the player, their summons and other enemies.
@export var death_blast_radius: float = 0.0
@export var death_blast_damage: float = 0.0
@export var remains: Remains = Remains.NOTHING
## How hard the blast hits walls. See Destruction.blast().
@export var blast_force: float = 0.0
