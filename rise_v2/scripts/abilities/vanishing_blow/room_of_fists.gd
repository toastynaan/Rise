extends Ability
## Room of Fists (Vanishing Blow, Void + Ki). Twelve fists reach out of the
## air in a circle around the thickest group. They strike inward one after
## another. The twelfth comes down from above and is a heavy blow. See
## FistClock.
##
## Values read from the data file: damage, cooldown, radius, range, last
## (times the damage of the twelfth), status_time, status_power.

const _GROUP_RADIUS: float = 3.0


func _activate() -> bool:
	var place: Vector3 = Targeting.densest(self, global_position, value("range", 14.0), _GROUP_RADIUS)
	if not Targeting.found(place):
		return false
	var clock: FistClock = FistClock.new()
	clock.radius = scaled_area(value("radius", 3.4))
	clock.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 5.0)
	clock.last_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("last", 3.0), 7.0)
	Level.of(self).add_child(clock)
	clock.global_position = RiftSpots.on_floor(HordeSim.find(self), place)
	Sfx.play(&"well", -8.0)
	return true
