extends Ability
## The Thing Below (Void + Soul). What lives in the hole breaches like a
## whale, arcs over the crowd and dives into the thickest group near. The
## hole is then where it dived. See ThingBreach.
##
## Values read from the data file: cooldown, damage (to everybody beneath it),
## crash (where it dives), radius, range, status_time, status_power.

const _NEAREST: float = 3.0


func _activate() -> bool:
	# A double has no hole of its own.
	if player.offense.double_share > 0.0:
		return false
	var hole: HungryHole = AbyssRule.get_hole(self)
	if hole == null or hole.is_held() or hole.pinned != null:
		return false
	var goal: Vector3 = RiftSpots.find_group(HordeSim.find(self), hole.global_position, _NEAREST, value("range", 12.0))
	if not goal.is_finite():
		return false
	var breach: ThingBreach = ThingBreach.new()
	breach.from = hole.global_position
	breach.to = goal
	breach.radius = scaled_area(value("radius", 2.2))
	breach.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	breach.crash_hit = make_hit(HitInfo.Kind.BLUNT, value("crash"), 8.0)
	Level.of(self).add_child(breach)
	return true
