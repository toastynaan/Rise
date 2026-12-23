class_name HitBonus
extends RefCounted
## Extra damage that depends on the enemy a hit lands on.
##
## Owned by HordeSim as `hit_bonus`. HordeDamage and BigEnemy multiply every
## hit by get_scale(). The Common passives set the shares.

const CLOSE: float = 4.0

## Front Line: the extra share against enemies within CLOSE meters.
var close_share: float = 0.0
## First Cut: the extra share against an enemy at full health.
var first_share: float = 0.0
## Where the player stands.
var origin: Vector3 = Vector3.ZERO


func get_scale(place: Vector3, health_ratio: float) -> float:
	var scale: float = 1.0
	if close_share > 0.0 and place.distance_squared_to(origin) <= CLOSE * CLOSE:
		scale += close_share
	if first_share > 0.0 and health_ratio >= 1.0:
		scale += first_share
	return scale
