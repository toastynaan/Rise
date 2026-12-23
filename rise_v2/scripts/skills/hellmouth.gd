extends ManualSkill
## Hellmouth, the class skill of the Hellfire line. The floor splits open
## where the camera looks. Spilled blood pours in and carries the light
## enemies standing in it. After a second it erupts. See HellMaw.
##
## Values read from the data file: cooldown, damage, range, reach (how far
## the blood comes from), radius and height (of the smallest column),
## full_blood (cells of blood for the largest), full_size and full_damage
## (what size and damage are multiplied by then), bodies (the most enemies
## it carries), status_time, status_power.
##
## With the "blood_downpour" trait the blood rains back, wet.

const _FORCE: float = 15.0


func _on_pressed() -> void:
	var maw: HellMaw = HellMaw.new()
	var area: float = player.stats.get_area_multiplier()
	maw.reach = value("reach", 10.0) * area
	maw.radius = value("radius", 2.0) * area
	maw.height = value("height", 4.5)
	maw.full_blood = value("full_blood", 110.0)
	maw.full_size = value("full_size", 3.0)
	maw.full_damage = value("full_damage", 2.5)
	maw.most_bodies = int(value("bodies", 30.0))
	maw.rains_back = player.traits.has(&"blood_downpour")
	maw.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), _FORCE)
	maw.hit.throws = true
	maw.hit.lift = 1.1
	maw.hit.bursts_wounds = true
	maw.hit.impact_damage = maw.hit.damage * 0.25
	Level.of(self).add_child(maw)
	maw.open(SkillAim.get_ground_point(player, value("range", 20.0)), SkillAim.get_flat_direction(player))
	start_cooldown()
