extends Ability
## Howl (Frost + Soul). The Spirit of Winter stops and howls toward the
## player, through the whole crowd between them. With no Spirit, a pale one
## comes for the howl and fades. See HowlWave.
##
## Values read from the data file: damage, cooldown, range (it waits until
## somebody is this near).

const _PALE_GAP: float = 9.0


func _activate() -> bool:
	if not Targeting.found(Targeting.nearest(self, global_position, value("range", 13.0))):
		return false
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 3.0))
	var wolf: SpiritWolf = SpiritWolf.find(self)
	# A double's howl comes from a pale one of its own.
	if wolf == null or player.offense.double_share > 0.0 or wolf.state in [SpiritWolf.State.BOUND, SpiritWolf.State.CARRY, SpiritWolf.State.GO]:
		wolf = SpiritWolf.call_to(player, _find_far_side(), true)
	wolf.howl(hit)
	return true


## Behind the thickest group near, seen from the player.
func _find_far_side() -> Vector3:
	var trail: WolfTrail = WolfTrail.new()
	var horde: HordeSim = HordeSim.find(self)
	trail.start(player, horde)
	trail.get_velocity(global_position, Vector3.ZERO, 1.0, 0.0)
	var place: Vector3 = trail.get_goal(1.0)
	if RiftSpots.flat_distance(place, player.global_position) < 3.0:
		place = player.global_position + SkillAim.get_flat_direction(player) * _PALE_GAP
	return RiftSpots.on_floor(horde, place)
