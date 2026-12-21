class_name DeathInfo
extends RefCounted
## Everything the gore systems need to know about one enemy death.
##
## HordeDamage fills one in when a swarm enemy dies, and HordeSim sends it
## with the `agent_killed` signal. Bosses, summons and thrown skeletons
## fill in their own. DeathDirector decides what the death looks like.

## Where the enemy's feet were.
var position: Vector3 = Vector3.ZERO
## Which way the enemy was facing, in radians around the up axis.
var yaw: float = 0.0
## Size of the body. 1 is a Crawler.
var body_scale: float = 1.0
var tint: Color = Color.WHITE
## The speed the body is thrown at.
var velocity: Vector3 = Vector3.ZERO
var kind: HitInfo.Kind = HitInfo.Kind.BLUNT
var cut_height: float = 0.6
var cut_diagonal: bool = false
## Copied from the hit. See HitInfo.
var is_secondary: bool = false
var thrown: bool = false
var xp_value: int = 1
## The kind of swarm enemy that died. Null for bosses and summons.
var type: EnemyType
