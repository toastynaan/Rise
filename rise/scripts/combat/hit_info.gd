class_name HitInfo
extends RefCounted
## Describes one hit: who dealt it and what it does to the target.
## A MeleeAttacker creates one for each target it hits and passes it to the
## target's Hurtbox.

## The character that dealt the hit.
var source: Node3D
var damage: float = 0.0
## Flat direction from the attacker to the target. Used for knockback.
var direction: Vector3 = Vector3.ZERO
## Starting speed of the push, in m/s. 0 means no knockback.
var knockback_speed: float = 0.0
## True if the hit should interrupt the target.
var causes_stagger: bool = false
