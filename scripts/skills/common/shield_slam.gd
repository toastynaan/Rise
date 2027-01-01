extends ManualSkill
## Shield Slam, the Guardian's skill. A blast around the player that throws
## light enemies back. Nothing can hurt the player for a moment after it.
##
## Values read from the data file: cooldown, damage, radius, force, guard
## (seconds without harm).


func _on_pressed() -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 18.0))
	hit.throws = true
	hit.lift = 0.5
	hit.impact_damage = hit.damage * 0.5
	KineticBlast.detonate(self, player.global_position, value("radius", 5.0) * player.stats.get_area_multiplier(), hit)
	player.health.block_damage_for(value("guard", 0.6))
	start_cooldown()
