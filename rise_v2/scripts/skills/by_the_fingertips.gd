extends ManualSkill
## By the Fingertips, the Hollow Reaper's skill. The hole jumps to where the
## player aims and opens to its full width. The normal enemies on it drop and
## hang from the rim. See HangingCrowd.
##
## Values read from the data file: cooldown, duration, most, range.
##
## Traits handled here:
##   lead_the_pit               the hole follows the player's aim
##   what_the_pit_gives_back    those left at the end fall in and are thrown up

## It never opens under the player.
const _NEAREST: float = 3.6


func _on_pressed() -> void:
	var hole: HungryHole = AbyssRule.get_hole(self)
	if hole == null:
		return
	var horde: HordeSim = HordeSim.find(self)
	var from: Vector3 = player.global_position
	var way: Vector3 = RiftSpots.flat(SkillAim.get_ground_point(player, value("range", 16.0)) - from)
	if way.length() < _NEAREST:
		way = SkillAim.get_flat_direction(player) * _NEAREST
	var goal: Vector3 = RiftSpots.find_open(horde, from + way)
	if not goal.is_finite():
		return
	hole.open_at(goal, value("duration", 3.0))
	var crowd: HangingCrowd = HangingCrowd.new()
	crowd.hole = hole
	crowd.most = int(value("most", 30.0))
	crowd.seconds = value("duration", 3.0)
	crowd.aim_range = value("range", 16.0)
	crowd.can_lead = player.traits.has(&"lead_the_pit")
	crowd.gives_back = player.traits.has(&"what_the_pit_gives_back")
	Level.of(self).add_child(crowd)
	VoidFx.implode(self, goal, HungryHole.WIDE + 1.0)
	SoulFx.ring(self, goal, HungryHole.WIDE)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"breach", -3.0)
	start_cooldown()
