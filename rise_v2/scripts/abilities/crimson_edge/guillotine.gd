extends Ability
## Guillotine (Crimson Edge: Blood + Blade). The blood on the floor nearby
## rises into one huge blade, which drops on the toughest enemy. The more
## blood, the bigger the blade. See FallingGuillotine.
##
## Values read from the data file: damage, cooldown, range, gather (how far
## it draws blood from), width and full_width (of the blade, in meters),
## full_blood (the wet cells that make the widest blade), full_damage (what
## the damage is multiplied by then).

const _FORCE: float = 6.0


func _activate() -> bool:
	var prey: Prey = Prey.toughest(self, global_position, value("range", 14.0))
	if prey == null:
		return false
	var blood: SpilledBlood = SpilledBlood.of(self)
	var full: int = int(value("full_blood", 60.0))
	var reach: float = scaled_area(value("gather", 9.0))
	var places: PackedVector3Array = blood.get_places(prey.get_place(), reach)
	var share: float = minf(float(blood.drink(prey.get_place(), reach, full)) / full, 1.0)

	var blade: FallingGuillotine = FallingGuillotine.new()
	blade.player = player
	blade.prey = prey
	blade.width = scaled_area(lerpf(value("width", 3.0), value("full_width", 9.0), share))
	blade.hit = make_hit(HitInfo.Kind.CUT, value("damage") * lerpf(1.0, value("full_damage", 2.5), share), _FORCE)
	blade.hit.finds_gap = true
	blade.fell.connect(func(way: Vector3) -> void:
		player.offense.report_cut(way, self)
		var middle: Vector3 = prey.get_place() + Vector3.UP
		SearingEdgeRule.leave(self, middle - way * blade.width * 0.5, middle + way * blade.width * 0.5, blade.hit))
	Level.of(self).add_child(blade)
	blade.draw_from(places)
	return true
