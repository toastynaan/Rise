extends Ability
## Blood Whip: a long lash in front of the player. It reaches further than any other
## sweep, and its end hits twice as hard. So it pays to keep enemies at its end.
##
##   blood_whip.tres    its numbers, upgrades and forms
##   whip_lash.gd       one lash: how it swings, whom it hits, how it looks
##
## Values read from the data file: damage, cooldown, reach, swing (radians to each
## side), tip (how much harder its end hits), tip_wounds, twins (1: it swings back
## at once), hooks (1: it pulls), spills (1: its end draws a line of blood), heads
## (Hydra: how many whips lash out at once, all around).
##
## Its forms can all be on at the same time.

const _TIME: float = 0.3
const _FORCE: float = 4.0

var _side: float = 1.0


func _activate() -> bool:
	var reach: float = scaled_area(value("reach", 5.0))
	var target: Vector3 = Targeting.nearest(self, global_position, reach)
	if not Targeting.found(target):
		return false
	var facing: Vector3 = (target - global_position).slide(Vector3.UP)
	facing = facing.normalized() if facing.length() > 0.1 else player.get_facing_direction()
	var heads: int = maxi(int(value("heads", 1.0)), 1)
	for n in heads:
		var way: Vector3 = facing.rotated(Vector3.UP, TAU * n / heads)
		_lash(way, reach, _side, 0.0)
		if is_on("twins"):
			_lash(way, reach, -_side, _TIME * 0.8)
	_side = -_side
	Sfx.play(&"slash", -6.0)
	return true


func _lash(facing: Vector3, reach: float, side: float, delay: float) -> void:
	var lash: WhipLash = WhipLash.new()
	lash.player = player
	lash.facing = facing
	lash.reach = reach
	lash.swing = value("swing", 1.35)
	lash.side = side
	lash.seconds = _TIME
	lash.delay = delay
	lash.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), _FORCE)
	lash.tip_hit = make_hit(HitInfo.Kind.CUT, value("damage") * value("tip", 2.0), _FORCE)
	lash.tip_hit.wounds = maxi(int(value("tip_wounds", 2.0)), 1)
	lash.pulls = is_on("hooks")
	lash.spills = is_on("spills")
	Level.of(self).add_child(lash)
