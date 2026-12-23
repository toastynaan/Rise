extends ManualSkill
## Fan of Knives, the Rogue's skill. Throws a fan of knives where the camera
## looks. See FlyingKnife.
##
## Values read from the data file: cooldown, damage, knives, spread (the
## whole fan, in radians), pierce, range.

const _HEIGHT: float = 1.1


func _on_pressed() -> void:
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var knives: int = int(value("knives", 9.0))
	var from: Vector3 = player.global_position + Vector3.UP * _HEIGHT
	for n in knives:
		var turn: float = (float(n) / (knives - 1) - 0.5) * value("spread", 1.2)
		var knife: FlyingKnife = FlyingKnife.new()
		knife.hit = make_hit(HitInfo.Kind.CUT, value("damage"), 3.0)
		knife.pierce = int(value("pierce", 4.0))
		knife.max_distance = value("range", 14.0)
		Level.of(self).add_child(knife)
		knife.launch(from, way.rotated(Vector3.UP, turn))
	player.offense.report_cut(way)
	Sfx.play(&"dash")
	start_cooldown()
