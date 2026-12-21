extends ManualSkill
## Command, the Necromancy class skill. Orders the whole army to charge
## the point the camera is looking at. Summons hit harder until the order
## ends.
##
## Values read from the data file: cooldown, range, time, damage (the
## multiplier while the order lasts).


func _on_pressed() -> void:
	var army: ArmySim = ArmySim.find(self)
	if army == null or army.get_count() == 0:
		return
	var point: Vector3 = SkillAim.get_ground_point(player, value("range", 24.0))
	army.command(point, value("time", 4.0), value("damage", 2.0))
	BlastRing.spawn(Level.of(self), point, 4.0)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"boss_roar", -8.0)
	start_cooldown()
