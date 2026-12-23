extends ManualSkill
## Call the Fallen, the Summoner's skill. Skeletons climb up in a ring where
## the camera looks and fight for a while.
##
## Values read from the data file: cooldown, count, life, range, damage,
## radius (the floor that breaks open under each).

const _RING: float = 1.8


func _on_pressed() -> void:
	var army: ArmySim = ArmySim.find(self)
	var horde: HordeSim = HordeSim.find(self)
	if army == null or horde == null:
		return
	var middle: Vector3 = SkillAim.get_ground_point(player, value("range", 12.0))
	var count: int = int(value("count", 4.0))
	for n in count:
		var place: Vector3 = middle + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / count) * _RING
		if not horde.nav.is_walkable_at(place):
			place = middle
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 6.0)
		hit.throws = true
		hit.lift = 1.4
		BoneEruption.spawn(army, place, value("radius", 1.6), hit, 0.05 * n)
		army.raise_passing(place, value("life", 12.0), definition.id)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"spell")
	start_cooldown()
