extends Ability
## The Inverted Hall (Frozen Dimension: Frost + Void). The air over the
## thickest group opens onto the same room, upside down and deep in winter.
## Icicles as long as pillars drop out of it, one after another, at the
## toughest enemies below. See UpsideHall. It is not a portal.
##
## Values read from the data file: damage (of one icicle), cooldown, range,
## radius (of the opening), icicles, burst (radius an icicle hurts),
## duration, status_time (of the freeze).

const _GROUP_RADIUS: float = 3.5


func _activate() -> bool:
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 15.0), _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	var hall: UpsideHall = UpsideHall.new()
	hall.radius = scaled_area(value("radius", 6.0))
	hall.duration = value("duration", 4.0)
	hall.icicles = int(value("icicles", 10.0))
	hall.burst = scaled_area(value("burst", 1.6))
	hall.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 6.0)
	Level.of(self).add_child(hall)
	hall.global_position = RiftSpots.on_floor(HordeSim.find(self), target)
	Sfx.play(&"well", -3.0)
	return true
