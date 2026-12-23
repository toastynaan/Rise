extends Ability
## Horizon Cut (Searing Edge: Fire + Blade). One burning cut as wide as the
## view sweeps forward, the way the camera looks. Its line then hangs across
## the room and ignites with the others. See HorizonBlade.
##
## Values read from the data file: damage, cooldown, length (how far it
## sweeps), width.

const _FORCE: float = 4.0
## It waits until somebody is in front of the player.
const _LOOK_AHEAD: float = 7.0


func _activate() -> bool:
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var ahead: Vector3 = global_position + way * _LOOK_AHEAD
	if not Targeting.found(Targeting.nearest(self, ahead, _LOOK_AHEAD)):
		return false
	var blade: HorizonBlade = HorizonBlade.new()
	blade.length = value("length", 20.0)
	blade.width = scaled_area(value("width", 24.0))
	blade.hit = make_hit(HitInfo.Kind.CUT, value("damage"), _FORCE)
	blade.hit.cut_height = SliceRules.CUT_AT_HIPS
	blade.hit.cut_diagonal = false
	Level.of(self).add_child(blade)
	blade.sweep(global_position, way)
	player.offense.report_cut(way, self)
	return true
