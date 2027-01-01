class_name HollowIceRule
extends AegisStep
## The Hollow Ice Fusion (Aegis + Frost). The broken barrier does not fly apart.
## It freezes into a hollow shell where the player stood, and up to 20 normal
## enemies near go on striking that. See HollowShells.

const SOURCE: StringName = &"hollow_ice"
const TIME: float = 3.0
const _MOST: int = 20
const _REACH: float = 4.0
const _DAMAGE: float = 30.0


func _on_horde_ready() -> void:
	super()
	barrier.piece_takers.append(_take_pieces)


func _end() -> void:
	barrier.piece_takers.erase(_take_pieces)


func _take_pieces(broken: BarrierBreak) -> bool:
	var shells: HollowShells = HollowShells.new()
	shells.places = [RiftSpots.on_floor(horde, broken.place)]
	shells.time_left = TIME
	shells.most = _MOST
	shells.reach = _REACH
	shells.breaks_on_hit = true
	shells.hit = player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE, 6.0, Schools.School.FROST)
	shells.hit.source = SOURCE
	shells.hit.is_secondary = true
	shells.add_class_steps(player)
	shells.stand(self)
	return true
