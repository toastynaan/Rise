extends ManualSkill
## Vigil, the Soulflame Adept's skill. The player's wisps fly out and stand in
## a circle where the camera looks, like candles. Then the circle burns
## inward. Every enemy that dies inside leaves a wisp. More wisps make a wider
## circle. With none it lights three small candles. See VigilCircle.
##
## Values read from the data file: cooldown, damage, range, radius (with
## three candles), per_wisp (added for each more), time (of one burn),
## status_time, status_power.
##
## Traits handled here:
##   kept_flame  the candles hunt when the circle has closed
##   last_light  then a blue flame stands up out of everyone who burns near

const _LEAST: int = 3
const _SMALL: float = 0.65


func _on_pressed() -> void:
	var places: PackedVector3Array = BlueWisps.of(self).take_all()
	var count: int = maxi(places.size(), _LEAST)
	var circle: VigilCircle = VigilCircle.new()
	circle.player = player
	circle.starts = places
	circle.candles = count
	circle.radius = (value("radius", 2.6) + value("per_wisp", 0.36) * (count - _LEAST)) * player.stats.get_area_multiplier()
	var strength: float = 1.0
	if places.is_empty():
		strength = _SMALL
	circle.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * strength, 0.0)
	circle.seconds = value("time", 2.4)
	circle.candles_hunt = player.traits.has(&"kept_flame")
	circle.is_last_light = player.traits.has(&"last_light")
	Level.of(self).add_child(circle)
	circle.global_position = SkillAim.get_ground_point(player, value("range", 14.0))
	start_cooldown()
