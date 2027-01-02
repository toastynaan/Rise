extends "res://scripts/abilities/common/well_ability.gd"
## Force Crush (Gravity). Opens a well that pulls a group together and crushes it
## a little. The wells of common/well_ability.gd. Better forms float what they hold
## and throw it.
##
##   force_crush.tres   its numbers, upgrades and forms
##   force_well.gd      what an open well does
##   look/              the black ball and what streams into it
##
## Values read from the data file, besides those of WellAbility: drop
## (damage of the fall, for wells that float), sling (damage of each body
## flung at the toughest enemy), sky (1: Falling Sky), thresh (damage of the swords of
## a well that turns, see Thresher), beat (damage of one beat of a well with
## a heart, see BeatingHeart), furnace (damage of a heart that swallows fire,
## see FurnaceHeart), bent (seconds of a black point that holds nobody and
## bends what flies past, see BentSpace).


## The swords of a Thresher grow with the well's crush damage.
const _CRUSH_SHARE: float = 0.08
const _FURNACE_BURN_TIME: float = 4.0
const _FURNACE_BURN: float = 4.0
## How far from the player the point of Bent Space hangs at most.
const _POINT_AHEAD: float = 5.0


func _activate() -> bool:
	return _open_point() if value("bent") > 0.0 else super()


## Bent Space: between the player and the thickest group, where shots pass.
func _open_point() -> bool:
	var group: Vector3 = Targeting.densest(self, global_position, value("range", 16.0), _GROUP_RADIUS)
	if not Targeting.found(group):
		return false
	var horde: HordeSim = HordeSim.find(self)
	var way: Vector3 = RiftSpots.flat(group - global_position).limit_length(_POINT_AHEAD)
	var spot: Vector3 = RiftSpots.find_open(horde, global_position + way, 3.0)
	if not spot.is_finite():
		return false
	var point: BentSpace = BentSpace.new()
	point.seconds = value("bent") * player.stats.get_duration_multiplier() + value("duration", 2.5) - definition.base_values["duration"]
	if value("crush") > 0.0:
		point.crush_hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("crush"), 0.0)
	Level.of(self).add_child(point)
	point.global_position = spot
	return true


func _make_well() -> WellField:
	var well: ForceWell = ForceWell.new()
	well.source = definition.id
	if value("drop", 0.0) > 0.0:
		well.drop_damage = make_hit(HitInfo.Kind.BLUNT, value("drop"), 0.0).damage
	if value("sling", 0.0) > 0.0:
		well.landing_hit = make_hit(HitInfo.Kind.BLUNT, value("sling"), 10.0)
	if value("thresh", 0.0) > 0.0:
		well.thresh_hit = make_lasting_hit(HitInfo.Kind.CUT, value("thresh") + value("crush", 0.0) * _CRUSH_SHARE, 0.0)
		well.thresh_hit.school = Schools.School.BLADE
	if value("beat", 0.0) > 0.0:
		well.beat_hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("beat"), 0.0)
	if value("furnace", 0.0) > 0.0:
		well.furnace_hit = make_other_lasting_hit(Schools.School.FIRE, HitInfo.Kind.BLUNT, value("furnace") + value("crush", 0.0) * _CRUSH_SHARE * 2.0, 0.0)
		add_status(well.furnace_hit, Status.Kind.BURNING, _FURNACE_BURN_TIME, _FURNACE_BURN)
	well.falls_up = is_on("sky")
	return well
