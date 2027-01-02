class_name HitInfo
extends RefCounted
## Describes one hit: how hard, what kind, and how it throws the target.
##
## An attack makes one HitInfo and passes it to the horde's damage functions.
## The same HitInfo can be reused for every target of that attack.

enum Kind {
	## Impact. Launches bodies. Breaks walls if the force is high enough.
	BLUNT,
	## Slicing. Kills split the body at a seam.
	CUT,
}

var damage: float = 0.0
## The school that dealt it. Decides which attribute it grew with.
var school: int = Schools.School.BLADE
var kind: Kind = Kind.BLUNT
## Speed, in m/s, given to a target that is knocked back or killed.
var force: float = 0.0
## Share of the force that goes upward. 0 is flat, 1 is as much up as away.
var lift: float = 0.4
## Where a cut lands on the body, from 0 (feet) to 1 (top of the head).
var cut_height: float = 0.6
## The way the blade was going, for a cut that pushes its targets another
## way. Zero means the way it pushes. See TwoSides.
var cut_way: Vector3 = Vector3.ZERO
## A diagonal cut also takes an arm off.
var cut_diagonal: bool = false
## If above 0, a normal enemy left with this share of its health or less
## dies at once. 0.25 means a quarter. Bosses ignore it.
var execute_below: float = 0.0
## True if the hit also kills any crawling enemy it touches. See HordeBodies.
var kills_felled: bool = false
## A cut takes limbs by how much health is left. These two take them
## whatever the health: an arm, or a leg.
var takes_arm: bool = false
var takes_leg: bool = false
## Always lands on an open side of a heavy enemy or boss, and takes one
## more piece of its armor whatever its health. See ArmorSides.
var finds_gap: bool = false
## Opens a heavy enemy's armor on the side it hits and the opposite one in
## a single blow, at the usual health. See ArmorSides.
var opens_both: bool = false
## A normal enemy it kills comes apart at every joint.
var shreds: bool = false
## A body it kills stays in one piece, however hard the hit was.
var keeps_whole: bool = false
## Hard ice struck. About half of those it kills break apart, even if they were only
## Chilled. Whoever is Frozen always does. See IceShatter.
var is_ice: bool = false
## Which way it goes through a body that it kills: that leaves a burnt hole in the
## chest. Zero leaves none. Flat and normalized. Lightning Spear.
var bore: Vector3 = Vector3.ZERO
## The cut lands a second time at once (Whetstone).
var strikes_twice: bool = false
## The cut lands again from the other side (Untouched). That last cut
## counts as secondary.
var strikes_back: bool = false
## True if a light enemy that survives is thrown through the air, along
## the hit's force and lift. It lands on its back.
var throws: bool = false
## Damage a thrown enemy takes when it lands, and deals to those it lands
## on. It takes it again from every wall it is driven into.
var impact_damage: float = 0.0
## True for damage caused by another hit's side effect, such as a body
## landing on enemies. Secondary hits never cause side effects themselves,
## which is what stops chain reactions from feeding themselves.
var is_secondary: bool = false
## True when the target is being hurled, not just hit. A thrown body always
## follows an exact arc, so its landing point is known.
var thrown: bool = false
## True if a body it kills near a wall is nailed to it. See WallPins.
var pins: bool = false
## True if a body it kills is gone at once, swallowed by the floor: no
## blood, no ragdoll.
var vanishes: bool = false
## The status the hit leaves on its target. See Status.
var status: Status.Kind = Status.Kind.NONE
## Seconds the status lasts.
var status_time: float = 0.0
## What the status needs: burn damage per second, the share of speed a
## chill takes, arc damage, and so on. See HordeStatus.apply().
var status_power: float = 0.0
## Lightning: seconds that the current holds its target still. It also burns, for
## `status_time` at `status_power` damage a second. See Electrocution.
var stun_time: float = 0.0
## Lightning: the share of its speed that the target loses, for `status_time`. A hit
## with this is a steady current. It lights the body up, but the body does not jerk,
## and a charge on it is not set off.
var slow: float = 0.0
## True for a freeze that ignores how many may be Frozen at once.
var freezes_all: bool = false
## How many wounds it opens on a target that survives. See Wounds.
var wounds: int = 0
## The damage those wounds store. It grows with Intelligence, where the hit
## itself grows with Might. Below 0 means the same as `damage`.
var wound_damage: float = -1.0
## True if it bursts every wound on what it touches.
var bursts_wounds: bool = false
## True once this attack has gone through a wound. See OpenVeinRule.
var passed_wound: bool = false
## The share of full health the player gets for each swarm enemy it kills.
## Blood Thralls set it. See BloodboundRule.
var feeds: float = 0.0
## True if a Twinsoul's echo or double dealt it. See SoulDoubles.
var is_double: bool = false
## True for a heavy blow of the Ki school. KiRules tells who listens.
var is_heavy_blow: bool = false
## What dealt the hit, for the damage breakdown: an ability's id, or one
## of the names in DamageLog. Empty counts as "other".
var source: StringName = &""


## What its wounds are opened with. See Wounds.open().
func get_wound_damage() -> float:
	if wound_damage < 0.0:
		return damage
	return wound_damage
