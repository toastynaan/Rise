extends ManualSkill
## Break the Vow, the Oathblade's skill. The player shatters their own barrier.
## Its pieces fly where the camera looks as swords, one for every ten points
## that were left, and come back to circle. The player is Broken. While already
## Broken the circling swords are thrown. See ShatterguardRule.
##
## Values read from the data file: cooldown, few (swords thrown when there is
## neither a barrier nor a ring of swords).


func _on_pressed() -> void:
	var rule: ShatterguardRule = ShatterguardRule.of(self)
	if rule == null:
		return
	var way: Vector3 = SkillAim.get_flat_direction(player)
	if player.barrier.is_up():
		rule.vow_way = way
		player.barrier.break_now(ShatterguardRule.VOW, false)
	else:
		if rule.swords.is_empty():
			rule.swords.arm(int(value("few", 4.0)), true)
		rule.swords.throw(way, ShatterguardRule.VOW_REACH)
	player.offense.report_cut(way)
	GameEvents.camera_shake_requested.emit(0.3)
	start_cooldown()
