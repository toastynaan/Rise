class_name LightningMove
extends Ability
## What all Lightning moves share: whoever they strike is stunned for a moment and
## burns, and nobody is pushed or torn apart.
##
## Values that every Lightning move reads from its data file:
##   damage         what the strike deals
##   stun           seconds the one it strikes stands still
##   status_time    seconds they burn
##   status_power   burn damage a second
## See Electrocution.


## A strike of this move. `share` is the share of its damage that it deals.
func make_strike(share: float = 1.0) -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * share, 0.0)
	hit.keeps_whole = true
	hit.stun_time = value("stun") * player.stats.get_duration_multiplier()
	return hit


## Where arcs leave the player.
func get_hand() -> Vector3:
	var place: Vector3 = player.get_global_transform_interpolated().origin
	var facing: Vector3 = player.get_facing_direction()
	return place + Vector3.UP * 1.25 + facing * 0.45 + facing.cross(Vector3.UP) * 0.28


static func get_chest(foe: Foe) -> Vector3:
	return foe.get_position() + Vector3.UP * 1.1 * foe.get_body_scale()
