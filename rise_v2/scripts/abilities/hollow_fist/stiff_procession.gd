extends Ability
## Stiff Procession (Necromancy + Ki). Four stiff corpses with paper seals on
## their brows rise and hop in step. Each landing knocks down the normal
## enemies close by. They hop toward the last place where the player landed a
## heavy blow. See StiffDead.
##
## Values read from the data file: damage (of a landing), cooldown, count,
## time (seconds), radius (of a landing), down (seconds on the floor).


func _activate() -> bool:
	var army: ArmySim = ArmySim.find(self)
	if army == null or army.horde == null or LightningTargets.nearest(self, global_position, 14.0) == null:
		return false
	var dead: StiffDead = StiffDead.new()
	dead.ability = self
	dead.army = army
	dead.count = int(value("count", 4.0))
	dead.seconds = value("time", 6.0) * player.stats.get_duration_multiplier()
	Level.of(self).add_child(dead)
	return true
