extends Ability
## Long Shadow (Soul + Necromancy). The player's shadow stretches over the
## floor toward the thickest group. Enemies in it are Marked, and more of
## the souls taken there make wraiths. See ShadowStrip and
## DeathDominionRule.
##
## Values read from the data file: cooldown, length, width, duration.

const _LOOK_REACH: float = 16.0


func _activate() -> bool:
	if DeathDominionRule.of(self) == null:
		return false
	var target: Vector3 = Targeting.densest(self, global_position, _LOOK_REACH, 3.0)
	if not Targeting.found(target):
		return false
	var strip: ShadowStrip = ShadowStrip.new()
	strip.way = RiftSpots.flat(target - player.global_position).normalized()
	strip.length = scaled_area(value("length", 12.0))
	strip.width = scaled_area(value("width", 3.6))
	strip.seconds = value("duration", 5.0) * player.stats.get_duration_multiplier()
	Level.of(self).add_child(strip)
	Sfx.play(&"spell", -5.0)
	return true
