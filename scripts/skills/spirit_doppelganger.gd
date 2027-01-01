extends ManualSkill
## Spirit Doppelganger, the Twinsoul's skill. The player's echo stops where
## it is and becomes a double that fires all the player fires. The echo goes
## on walking. See SoulDoubles.
##
## Values read from the data file: cooldown, duration, damage and radius (of
## the burst as it appears), status_time, status_power.
##
## Trait handled here: beside_yourself. A second double stands where the
## player is.


func _on_pressed() -> void:
	var doubles: SoulDoubles = SoulDoubles.of(self)
	var place: Vector3 = doubles.get_echo_place()
	if not place.is_finite():
		place = player.global_position
	var time: float = value("duration", 8.0) * player.stats.get_duration_multiplier()
	var is_planted: bool = _plant(doubles, place, time)
	if player.traits.has(&"beside_yourself"):
		is_planted = _plant(doubles, player.global_position, time) or is_planted
	if not is_planted:
		return
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"raise")
	start_cooldown()


func _plant(doubles: SoulDoubles, place: Vector3, time: float) -> bool:
	if not doubles.plant(place, time):
		return false
	Hits.circle(self, place, value("radius", 3.0) * player.stats.get_area_multiplier(), make_hit(HitInfo.Kind.BLUNT, value("damage"), 5.0))
	SoulFx.ring(self, place, value("radius", 3.0))
	return true
