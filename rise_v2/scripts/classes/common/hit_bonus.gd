class_name HitBonus
extends RefCounted
## Extra damage that depends on the enemy a hit lands on.
##
## Owned by HordeSim as `hit_bonus`. HordeDamage and BigEnemy multiply every
## hit by get_scale(). The rules of the Common classes set the shares, and
## Giant's Knuckle its chance.

const CLOSE: float = 4.0
const GIANT_SCALE: float = 15.0

## Front Line: the extra share against enemies within CLOSE meters.
var close_share: float = 0.0
## First Cut: the extra share against an enemy at full health.
var first_share: float = 0.0
## Giant's Knuckle: the chance for GIANT_SCALE times the damage. It is off
## while another trophy deals damage.
var giant_chance: float = 0.0
var is_giant_off: bool = false
## Where the player stands.
var origin: Vector3 = Vector3.ZERO


func get_scale(place: Vector3, health_ratio: float) -> float:
	var scale: float = 1.0
	if close_share > 0.0 and place.distance_squared_to(origin) <= CLOSE * CLOSE:
		scale += close_share
	if first_share > 0.0 and health_ratio >= 1.0:
		scale += first_share
	if giant_chance > 0.0 and not is_giant_off and randf() < giant_chance:
		scale *= GIANT_SCALE
	return scale
