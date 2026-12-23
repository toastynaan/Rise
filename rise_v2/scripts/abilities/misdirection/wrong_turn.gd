extends Ability
## Wrong Turn (Misdirection, Aegis + Void). A rift hangs in front of the
## toughest enemy near. Its near blows and shots go in and come out in the
## middle of the thickest group. See WrongTurnRift.
##
## Values read from the data file: damage, cooldown, range, time, boss_time,
## radius (of a blow as it comes out), status_time, status_power.


func _activate() -> bool:
	var foe: Foe = LightningTargets.toughest(self, global_position, value("range", 14.0))
	if foe == null:
		return false
	var rift: WrongTurnRift = WrongTurnRift.new()
	rift.foe = foe
	rift.left = value("boss_time" if foe.get_boss() != null else "time", 4.0) * player.stats.get_duration_multiplier()
	rift.radius = scaled_area(value("radius", 2.4))
	rift.make_blow = _make_blow
	Level.of(self).add_child(rift)
	Sfx.play(&"spell", -6.0)
	return true


## `worth` is how much its owner weighs. See AegisReflections.
func _make_blow(worth: float) -> HitInfo:
	return make_hit(HitInfo.Kind.BLUNT, value("damage") * worth, 8.0)
