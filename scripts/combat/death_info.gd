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
## The limbs it had already lost, one bit per MannequinSpec.Part.
var missing: int = 0
## How far past zero the last hit went, as a share of its full health. A
## body hit far too hard comes apart.
var overkill: float = 0.0
## Which way the hit went through the chest, or zero. See HitInfo.bore.
var bore: Vector3 = Vector3.ZERO
## Copied from the hit. See HitInfo.
var source: StringName = &""
var school: int = Schools.School.BLADE
var feeds: float = 0.0
var is_secondary: bool = false
var thrown: bool = false
var pins: bool = false
var vanishes: bool = false
## True if a heavy blow of the player killed it. See KiRules.
var is_heavy_blow: bool = false
## True if it died Frozen or Brittle: a statue that shatters. See IceShatter.
var iced: bool = false
## True if a blow of hard ice breaks the body apart, though it was not Frozen. Only
## how it looks: what listens for the Frozen does not count it.
var shatters: bool = false
var xp_value: int = 1
## The statuses the enemy had when it died, as Status flags. 0 for none.
var statuses: int = 0
## The health a Marked enemy gives the player by dying.
var mark_power: float = 0.0
## The kind of swarm enemy that died. Null for bosses and summons.
var type: EnemyType


## The same as one number for the body shader: 0 for no hole, else 1 + the angle
## of the hole around the body's own up axis.
func get_bore_turn() -> float:
	if bore == Vector3.ZERO:
		return 0.0
	var way: Vector3 = bore.rotated(Vector3.UP, -yaw)
	return 1.0 + fposmod(atan2(way.x, way.z), TAU)
