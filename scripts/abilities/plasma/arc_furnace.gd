extends Ability
## Arc Furnace (Plasma: Fire + Lightning). Two orbs circle wide of the player
## on opposite sides, with a beam between them that turns like the hand of a
## clock. What an orb touches is left Burning and Shocked. The orbs are
## FurnaceOrbs.
##
## Values read from the data file: damage (of an orb's touch), cooldown,
## duration, radius (how far out they circle), turn (radians a second),
## status_time, status_power (of the fire).

var _orbs: FurnaceOrbs


func _activate() -> bool:
	if is_instance_valid(_orbs) or PlasmaRule.find(self) == null:
		return false
	if not Targeting.found(Targeting.nearest(self, global_position, value("range", 14.0))):
		return false
	_orbs = FurnaceOrbs.new()
	_orbs.player = player
	_orbs.radius = scaled_area(value("radius", 5.5))
	_orbs.turn = value("turn", 2.0)
	_orbs.time_left = value("duration", 6.0) * player.stats.get_duration_multiplier()
	_orbs.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 3.0)
	Level.of(self).add_child(_orbs)
	_orbs.start()
	Sfx.play(&"spell", -4.0)
	return true
