extends Ability
## Crossed Skies (Lightning + Void). Normal enemies close to the player
## trade places with as many from the far side of the crowd, one pair after
## another. See SkyCrossing.
##
## Values read from the data file: damage (of a bolt), cooldown, pairs, near
## (reach around the player), far (how far off the others may be),
## status_time, status_power (arc damage of those who traded).

const _LEAST: int = 2


func _activate() -> bool:
	var crossing: SkyCrossing = SkyCrossing.new()
	crossing.player = player
	crossing.find_pairs(HordeSim.find(self), scaled_area(value("near", 6.0)), value("far", 22.0), int(value("pairs", 8.0)))
	if crossing.pairs.size() < _LEAST:
		crossing.free()
		return false
	crossing.hit = DimensionalStormRule.make_bolt_hit(player, definition.id, value("damage"))
	crossing.shock = make_hit(HitInfo.Kind.BLUNT, 0.0, 0.0)
	Level.of(self).add_child(crossing)
	Sfx.play(&"spell", -5.0)
	return true
