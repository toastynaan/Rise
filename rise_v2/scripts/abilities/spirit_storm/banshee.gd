extends Ability
## Banshee (Lightning + Soul). A woman of lightning runs from standing soul to
## standing soul and screams at each. With no souls she visits the nearest
## enemies. See BansheeRun.
##
## Values read from the data file: damage (of a scream), cooldown, stops,
## radius (of a scream), range (how far the first stop may be), few (stops
## when there are no souls), status_time, status_power (arc damage).


func _activate() -> bool:
	var souls: StandingSouls = SpiritStormRule.get_souls(self)
	if souls == null:
		return false
	var reach: float = value("range", 16.0)
	var run: BansheeRun = BansheeRun.new()
	run.follows_souls = souls.nearest(global_position, reach) != null
	run.stops_left = int(value("stops", 8.0))
	if not run.follows_souls:
		if LightningTargets.nearest(self, global_position, reach) == null:
			run.free()
			return false
		run.stops_left = int(value("few", 3.0))
	run.reach = reach
	run.radius = scaled_area(value("radius", 3.0))
	run.hit = SpiritStormRule.make_side_hit(player, definition.id, value("damage"), value("status_time", 4.0), value("status_power", 4.0))
	Level.of(self).add_child(run)
	run.global_position = global_position
	Sfx.play(&"spell", -4.0)
	return true
