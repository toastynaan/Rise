extends Ability
## Crimson Glacier (Blood + Frost). All spilled blood nearby erupts as red
## ice. See RedEruption.
##
## Values read from the data file: damage, cooldown, range, force, cells
## (the most cells of blood that erupt).

## With less blood than this near, it draws some from the closest group.
const _LEAST: int = 6
const _GROUP_RADIUS: float = 2.5
const _DRAWN_POOL: float = 1.6
const _MOST_CUT: int = 8


func _activate() -> bool:
	var reach: float = value("range", 11.0)
	var blood: SpilledBlood = SpilledBlood.of(self)
	var target: Vector3 = Targeting.densest(self, global_position, reach, _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	if blood.get_places(global_position, reach).size() < _LEAST:
		blood.spill(target, _DRAWN_POOL)
		HordeSim.find(self).wounds.open_around(target, _GROUP_RADIUS, _MOST_CUT, 1, value("damage") * 0.5)
		BloodFx.burst(self, target, _GROUP_RADIUS)
	var eruption: RedEruption = RedEruption.new()
	eruption.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 8.5))
	eruption.release(self, global_position, reach, int(value("cells", 45.0)))
	return true
