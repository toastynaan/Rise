class_name ShockArc
extends RefCounted
## One arc that waits for the next tick. See ShockArcs.

## The enemy that was discharged. It may have died since.
var source: Foe
var place: Vector3
var damage: float
## Set when the arc must go to one enemy.
var to: Foe
## Conduction: [kind, seconds, power], or empty. See CarriedStates.
var state: Array = []
## Storm Edge: the cut that goes along, or null.
var cut: HitInfo
## It leaves a Frozen enemy and takes the ice along. See AbsoluteStormRule.
var is_cold: bool = false
## What the standing souls it went over multiply its damage by. See
## SpiritStormRule.
var boost: float = 1.0
