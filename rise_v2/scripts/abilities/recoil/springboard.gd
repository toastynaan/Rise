extends Ability
## Springboard (Force, with the Recoil Fusion). A disc of force opens in the
## air above the thickest group. A player who flies or jumps into it is fired
## again, as far as the last time, and the disc is driven down onto the group.
## See ForceDisc.
##
## Values read from the data file: cooldown, damage, time, discs, radius (of the
## blow below a disc).

const _NEAREST: float = 3.0
const _FURTHEST: float = 14.0
const _APART: float = 5.0
const _FORCE: float = 9.0


func _activate() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	var here: Vector3 = player.global_position
	var place: Vector3 = RiftSpots.find_group(horde, here, _NEAREST, _FURTHEST)
	if not place.is_finite():
		return false
	_open(place)
	for n in int(value("discs", 1.0)) - 1:
		var next: Vector3 = RiftSpots.find_other_group(horde, here, _FURTHEST, place, _APART)
		if next.is_finite():
			_open(next)
			place = next
	Sfx.play(&"spell", -9.0)
	return true


func _open(place: Vector3) -> void:
	var disc: ForceDisc = ForceDisc.new()
	disc.player = player
	disc.left = value("time", 4.0) * player.stats.get_duration_multiplier()
	disc.radius = scaled_area(value("radius", 3.0))
	disc.make_blow = _make_blow
	Level.of(self).add_child(disc)
	disc.global_position = place


func _make_blow() -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), _FORCE)
	hit.throws = true
	hit.lift = 0.5
	return hit
