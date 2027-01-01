extends ManualSkill
## White Thread, the Rimestorm Mage's skill. For four seconds a thread of
## white lightning steps from body to body, always toward where the camera
## looks, so the player draws its path. Each enemy it enters is Frozen and
## Shocked. The thread itself is a ThreadRun.
##
## Values read from the data file: cooldown, damage, bodies, time, freeze
## (seconds), status_time, status_power (arc damage), storm (seconds).
##
## Traits handled here:
##   back_down_the_line   at the end lightning runs back along the thread and
##                        sets everyone off
##   the_absolute_storm   for a few seconds every Frozen enemy is Shocked as
##                        well. See AbsoluteStormRule

var _run: ThreadRun


func _on_pressed() -> void:
	if is_instance_valid(_run) or LightningTargets.nearest(self, player.global_position, value("range", 14.0)) == null:
		return
	_run = ThreadRun.new()
	_run.player = player
	_run.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	_run.bodies = int(value("bodies", 20.0))
	_run.time_left = value("time", 4.0)
	_run.freeze_time = value("freeze", 4.0) * player.stats.get_duration_multiplier()
	_run.comes_back = player.traits.has(&"back_down_the_line")
	Level.of(self).add_child(_run)
	var rule: AbsoluteStormRule = AbsoluteStormRule.of(self)
	if rule != null and player.traits.has(&"the_absolute_storm"):
		rule.start_storm(value("storm", 8.0) * player.stats.get_duration_multiplier(), _run.hit.status_power)
	LightningFx.burst(self, player.global_position, 1.6)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"spell")
	start_cooldown()
