extends ManualSkill
## Human Cannon, the Recoil Knight's skill. Fires the player where the camera
## looks, as if the barrier had five dents. Real dents are used up too, and each
## makes the crater wider. While Broken it goes half as far. See RecoilFlight.
##
## Values read from the data file: cooldown, dents, broken (share of the way
## while Broken).


func _on_pressed() -> void:
	var rule: RecoilRule = RecoilRule.of(self)
	if rule == null:
		return
	var dents: int = int(value("dents", 5.0))
	var share: float = 1.0 if player.barrier.is_up() else value("broken", 0.5)
	rule.flight.fire(SkillAim.get_flat_direction(player), dents * RecoilRule.METERS_PER_DENT * share, dents, rule.use_dents())
	start_cooldown()
