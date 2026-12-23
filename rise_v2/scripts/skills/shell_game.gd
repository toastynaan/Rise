extends ManualSkill
## Shell Game, the Hollow Ice class skill. Four hollow shells of the player
## appear in a ring at the point they aim at. Up to 40 normal enemies near turn
## on them and freeze to them. Then all four shatter. The barrier is untouched.
## See HollowShells.
##
## With "flying_splinters" (Epic) every shell throws splinters as it shatters.
## With "the_empty_king" (Mythic) a fifth one stands in the middle, crowned and
## twice as tall. It hurts and freezes everyone within 8 m.
##
## Values read from the data file: cooldown, damage, time, range, ring, reach,
## bodies.

const _SHELLS: int = 4
const _KING_WORTH: float = 0.6


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var middle: Vector3 = SkillAim.get_ground_point(player, value("range", 15.0))
	var shells: HollowShells = HollowShells.new()
	for n in _SHELLS:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * (n + 0.5) / _SHELLS)
		var place: Vector3 = RiftSpots.find_open(horde, middle + way * value("ring", 3.0))
		shells.places.append(RiftSpots.on_floor(horde, place if place.is_finite() else middle))
	shells.time_left = value("time", 3.0)
	shells.most = int(value("bodies", 40.0))
	shells.reach = value("reach", 12.0)
	shells.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 6.0)
	shells.add_class_steps(player)
	if player.traits.has(&"the_empty_king"):
		shells.king = shells.places.size()
		shells.places.append(RiftSpots.on_floor(horde, middle))
		shells.king_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _KING_WORTH, 4.0)
		shells.king_hit.source = &"the_empty_king"
	shells.stand(self)
	start_cooldown()
