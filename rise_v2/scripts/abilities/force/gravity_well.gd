extends Ability
## Gravity Well (Force). Opens a well at the thickest group of enemies and
## drags them together.
##
## Values read from the data file: cooldown, radius, duration, range,
## crush (damage when it closes), release (damage of the outward blast
## when it closes), release_force.

const _GROUP_RADIUS: float = 4.0


func _activate() -> bool:
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 16.0), _GROUP_RADIUS)
	if not Targeting.found(target):
		return false

	var well: WellField = WellField.new()
	well.radius = scaled_area(value("radius", 5.0))
	well.duration = value("duration", 3.0) * player.stats.get_duration_multiplier()
	if value("crush", 0.0) > 0.0:
		well.crush_hit = make_hit(HitInfo.Kind.BLUNT, value("crush"), 0.0)
	if value("release", 0.0) > 0.0:
		well.release_hit = make_hit(HitInfo.Kind.BLUNT, value("release"), value("release_force", 14.0))
	Level.of(self).add_child(well)
	well.global_position = target
	return true
