extends ManualSkill
## Shell Breaker, the class skill of the Gauntlet Knight (Broken Guard). The
## player punches their own barrier from the inside. All that is left of it
## flies where they aim as one wall of light. The fuller the barrier, the wider
## the wall. The player is Broken then, with eight plates on their fists. See
## BrokenGuardRule.
##
## If they are Broken already, they throw every plate that is left at once in a
## fan, or one new plate if there is none.
##
## Values read from the data file: cooldown, damage (of the wall), widest,
## narrowest, reach, fan (radians between two plates), status_time.


func _on_pressed() -> void:
	var rule: BrokenGuardRule = BrokenGuardRule.find(self)
	if rule == null or rule.aegis == null or not player.barrier.is_active():
		return
	var way: Vector3 = SkillAim.get_flat_direction(player)
	start_cooldown()
	KiFx.punch(self, player.global_position + Vector3.UP * 1.3, player.global_position + way * 2.2 + Vector3.UP * 1.3, 2.0, true)
	if player.barrier.is_broken():
		_throw_fan(rule, way)
		return
	var broken: BarrierBreak = player.barrier.break_now(definition.id, false)
	var width: float = lerpf(value("narrowest", 2.5), value("widest", 8.0), broken.share_left) * player.stats.get_area_multiplier()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 3.0)
	GuardPlates.of(self).send(player.global_position + way * 0.8, way, value("reach", 14.0), width * 0.5, hit, GuardPlates.Shape.WALL)
	GameEvents.camera_shake_requested.emit(0.5)
	HitStop.stop(0.05)
	Sfx.play(&"judgement", -4.0)


func _throw_fan(rule: BrokenGuardRule, way: Vector3) -> void:
	rule.plates = maxi(rule.plates, 1)
	var count: int = rule.plates
	for n in count:
		rule.send_plate(way.rotated(Vector3.UP, (n - (count - 1) * 0.5) * value("fan", 0.2)))
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"cleave", -5.0)
