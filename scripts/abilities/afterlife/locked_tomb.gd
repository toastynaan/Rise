extends Ability
## Locked Tomb (Afterlife, Soul + Aegis). A tomb of pale light closes around
## the toughest enemy near and the light ones beside it. Each blow the player
## takes echoes inside. See TombOfLight.
##
## Values read from the data file: cooldown, damage (of one echo), range, time,
## most (light enemies locked in), status_time, status_power.


func _activate() -> bool:
	var foe: Foe = LightningTargets.toughest(self, global_position, value("range", 13.0))
	if foe == null:
		return false
	var tomb: TombOfLight = TombOfLight.new()
	tomb.first = foe
	tomb.left = value("time", 4.0) * player.stats.get_duration_multiplier()
	tomb.most = int(value("most", 10.0))
	tomb.echo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	tomb.echo.is_secondary = true
	tomb.source = definition.id
	Level.of(self).add_child(tomb)
	tomb.lock(foe.get_position(), global_position)
	return true
