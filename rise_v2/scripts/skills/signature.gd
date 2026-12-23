extends ManualSkill
## Signature, the class skill of the Searing Edge line. The pattern of
## hanging lines is stamped again where the player aims, twice as large, and
## ignites at once. The copy leaves no lines behind, and the pattern itself
## hangs on. With nothing hanging it stamps a single cross.
##
## Values read from the data file: cooldown, damage (of each line), range,
## size, delay (seconds between the stamp and its fire), status_time,
## status_power.

const _FORCE: float = 9.0


func _on_pressed() -> void:
	var rule: SearingEdgeRule = SearingEdgeRule.find(self)
	if rule == null:
		return
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), _FORCE)
	var place: Vector3 = SkillAim.get_ground_point(player, value("range", 22.0))
	var size: float = value("size", 2.0) * player.stats.get_area_multiplier()
	var count: int = rule.stamp(place, SkillAim.get_flat_direction(player), size, hit, value("delay", 0.18))
	FireFx.ring(self, place, 2.0 + minf(count * 0.2, 3.0))
	GameEvents.camera_shake_requested.emit(0.3)
	HitStop.stop(0.04)
	Sfx.play(&"judgement", -1.0)
	start_cooldown()
