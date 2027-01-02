class_name TwoCircles
extends RefCounted
## Two Circles: every slash of Blade Orbit that goes round the player also goes
## round the toughest enemy near. Used by blade_orbit.gd.
##
##   var far: Vector3 = TwoCircles.find(player)
##   TwoCircles.show_jump(player, from, to)

const _REACH: float = 15.0


## Where the toughest enemy stands. Targeting.NONE when there is nobody.
static func find(player: PlayerController) -> Vector3:
	var foe: Foe = LightningTargets.toughest(player, player.global_position, _REACH)
	if foe == null:
		return Targeting.NONE
	return foe.get_position()


## The slash vanishes at one place and comes out at the other.
static func show_jump(player: PlayerController, from: Vector3, to: Vector3) -> void:
	VoidFx.blink(player, from, to)
