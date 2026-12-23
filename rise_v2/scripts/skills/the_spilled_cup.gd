extends ManualSkill
## The Spilled Cup, the Soul Reaver's skill. It spends the Souls the player
## holds, thirty at most, and pours them forward as a red flood. More Souls
## make it wider. What it drains flows back as healing, enough for at most
## half of the Souls spent. See CupFlood.
##
## With no Souls it is a narrow, weaker stream.
##
## Values read from the data file: cooldown, damage, force, souls (the most
## it spends), width (half of it, with none), per_soul (added to that),
## wounds, status_time, status_power.
##
## Traits handled here:
##   ebb             the flood turns where it ends and runs back to the player
##   bottomless_cup  where it ends a whirlpool stays. See BottomlessCup

const _EMPTY_STRENGTH: float = 0.6
const _START: float = 1.4


func _on_pressed() -> void:
	var spent: int = mini(player.souls.current, int(value("souls", 30.0)))
	player.souls.spend(spent)
	var fill: float = spent / maxf(value("souls", 30.0), 1.0)
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var flood: CupFlood = CupFlood.new()
	flood.player = player
	flood.half_width = (value("width", 1.2) + value("per_soul", 0.07) * spent) * player.stats.get_area_multiplier()
	flood.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * lerpf(_EMPTY_STRENGTH, 1.0, fill), value("force", 7.0))
	flood.hit.wounds = int(value("wounds", 2.0))
	flood.most_healing = maxf(spent * 0.5, 2.0) * SoulReaverRule.PER_SOUL
	flood.ebbs = player.traits.has(&"ebb")
	flood.has_whirlpool = player.traits.has(&"bottomless_cup")
	Level.of(self).add_child(flood)
	flood.launch(player.global_position + way * _START, way)
	for n in mini(spent, 12):
		var side: Vector3 = way.cross(Vector3.UP) * randf_range(-1.0, 1.0)
		SoulThreads.of(self).flash(player.global_position + Vector3.UP * 1.2, player.global_position + way * randf_range(2.0, 4.0) + side * flood.half_width + Vector3.UP * randf_range(0.2, 1.6), 0.08, 0.3)
	SoulFx.implode(self, player.global_position, 2.4)
	start_cooldown()
