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
var kind: Kind = Kind.BLUNT
## Speed, in m/s, given to a target that is knocked back or killed.
var force: float = 0.0
## Share of the force that goes upward. 0 is flat, 1 is as much up as away.
var lift: float = 0.4
## Where a cut lands on the body, from 0 (feet) to 1 (top of the head).
var cut_height: float = 0.6
## A diagonal cut also takes an arm off.
var cut_diagonal: bool = false
## If above 0, a normal enemy left with this share of its health or less
## dies at once. 0.25 means a quarter. Bosses ignore it.
var execute_below: float = 0.0
## True for damage caused by another hit's side effect, such as a body
## landing on enemies. Secondary hits never cause side effects themselves,
## which is what stops chain reactions from feeding themselves.
var is_secondary: bool = false
## True when the target is being hurled, not just hit. A thrown body always
## follows an exact arc, so its landing point is known.
var thrown: bool = false
## What dealt the hit, for the damage breakdown: an ability's id, or one
## of the names in DamageLog. Empty counts as "other".
var source: StringName = &""
