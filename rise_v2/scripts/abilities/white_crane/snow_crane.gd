extends Ability
## Snow Crane (Ki + Frost). A crane of ice glides low over the crowd, the way
## the player looks. The tips of its wings freeze enemies, by turns left and
## right. See GlidingCrane.
##
## Values read from the data file: damage, cooldown, distance, freezes (most
## enemies), freeze (seconds), speed.


func _activate() -> bool:
	var distance: float = value("distance", 16.0)
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var from: Vector3 = global_position
	if LightningTargets.along(self, from, from + way * distance, GlidingCrane.TIP, {}).is_empty():
		return false
	var crane: GlidingCrane = GlidingCrane.new()
	crane.player = player
	crane.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	crane.distance = distance
	crane.speed = value("speed", 15.0)
	crane.freezes = int(value("freezes", 14.0))
	crane.freeze_time = value("freeze", 3.5) * player.stats.get_duration_multiplier()
	Level.of(self).add_child(crane)
	crane.launch(from, way)
	Sfx.play(&"spell", -5.0)
	return true
