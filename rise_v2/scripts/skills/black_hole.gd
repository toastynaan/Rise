extends ManualSkill
## Black Hole, the Riftwalker's class skill. Opens a black hole on the point
## the camera looks at. It drags every enemy near to its middle, then
## crushes them and leaves the survivors Corrupted. See HoleField.
##
## While open it counts as a gravity well, so abilities that aim at the
## thickest group aim at it.
##
## Values read from the data file: cooldown, damage (the crush), radius,
## range, duration, pull, fall (damage of a body out of the White Hole),
## status_time, status_power (extra damage taken).
##
## Trait handled here: white_hole.


func _on_pressed() -> void:
	var hole: HoleField = HoleField.new()
	hole.radius = value("radius", 7.0) * player.stats.get_area_multiplier()
	hole.duration = value("duration", 2.5) * player.stats.get_duration_multiplier()
	hole.pull_speed = value("pull", 16.0)
	hole.crush_hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	hole.has_far_side = player.traits.has(&"white_hole")
	hole.fall_damage = make_hit(HitInfo.Kind.BLUNT, value("fall", 20.0), 0.0).damage
	Level.of(self).add_child(hole)
	hole.global_position = SkillAim.get_ground_point(player, value("range", 20.0))
	GameEvents.camera_shake_requested.emit(0.3)
	start_cooldown()
