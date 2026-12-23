extends ManualSkill
## Break the Oath, the Tomb Templar's skill. The player breaks their own
## barrier. Up to eight summons appear in a row in front of them, lock shields,
## march where the camera looks and plant themselves as shield-bearers. While
## already Broken three passing dead march. See DeathwatchRule and OathMarch.
##
## Values read from the data file: cooldown.


func _on_pressed() -> void:
	var rule: DeathwatchRule = DeathwatchRule.of(self)
	if rule == null:
		return
	var way: Vector3 = SkillAim.get_flat_direction(player)
	if player.barrier.is_up():
		rule.oath_way = way
		player.barrier.break_now(DeathwatchRule.OATH, false)
	else:
		rule.march(DeathwatchRule.PASSING, way, false)
	start_cooldown()
