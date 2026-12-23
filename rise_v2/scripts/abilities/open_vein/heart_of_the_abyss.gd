extends Ability
## Heart of the Abyss (Blood + Void). Hangs a black heart over the thickest
## group. See AbyssHeart for what it does.
##
## Values read from the data file: damage (of each wound), cooldown, range,
## duration, beat (seconds), wounded (how many Bleeding enemies each beat
## reaches), reach (how far it reaches), status_time, status_power.

const _GROUP_RADIUS: float = 4.0


func _activate() -> bool:
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 15.0), _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	var heart: AbyssHeart = AbyssHeart.new()
	heart.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	heart.time_left = value("duration", 6.0) * player.stats.get_duration_multiplier()
	heart.beat = value("beat", 1.0)
	heart.most = int(value("wounded", 20.0))
	heart.reach = value("reach", 25.0)
	Level.of(self).add_child(heart)
	heart.global_position = RiftSpots.on_floor(HordeSim.find(self), target)
	Sfx.play(&"well", -6.0)
	return true
