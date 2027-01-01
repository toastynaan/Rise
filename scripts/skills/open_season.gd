extends ManualSkill
## Open Season, the Headtaker's skill. Blades hang over up to 25 Marked
## enemies in the direction the player aims, for three seconds. All of them
## are Condemned, and the usual limit does not count for them. With none
## Marked it Marks the nearest five first. See DeathWarrantRule.
##
## Values read from the data file: cooldown, range, width (how far to the side
## it looks, as the lowest cosine), most, first (Marked when nobody is), time.


func _on_pressed() -> void:
	var rule: DeathWarrantRule = DeathWarrantRule.find(self)
	if rule == null:
		return
	var foes: Array[Foe] = _find(true)
	if foes.is_empty():
		foes = _find(false).slice(0, int(value("first", 5.0)))
		for foe in foes:
			MarkRules.find(self).mark_foe(foe)
	foes = foes.slice(0, int(value("most", 25.0)))
	if foes.is_empty():
		return
	rule.condemn(foes, value("time", 3.0) * player.stats.get_duration_multiplier())
	SoulFx.sweep(self, player.global_position, SkillAim.get_flat_direction(player), 5.0, PI, 0.3)
	SoulFx.flash(self, player.global_position, 8.0)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"judgement", -2.0)
	start_cooldown()


## Those ahead of the player, the nearest first.
func _find(only_marked: bool) -> Array[Foe]:
	var marks: MarkRules = MarkRules.find(self)
	var here: Vector3 = player.global_position
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	var found: Array[Foe] = []
	for foe in LightningTargets.around(self, here, value("range", 16.0)):
		var way: Vector3 = RiftSpots.flat(foe.get_position() - here)
		if way.normalized().dot(ahead) < value("width", 0.4) and way.length() > 1.5:
			continue
		var is_marked: bool = marks.is_marked(foe.get_index()) if foe.get_index() != -1 else marks.is_boss_marked(foe.get_boss())
		if is_marked or not only_marked:
			found.append(foe)
	found.sort_custom(func(a: Foe, b: Foe) -> bool:
		return a.get_position().distance_squared_to(here) < b.get_position().distance_squared_to(here))
	return found
