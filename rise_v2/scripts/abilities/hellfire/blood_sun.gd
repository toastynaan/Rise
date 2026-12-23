extends Ability
## Blood Sun (Hellfire: Fire + Blood). A sphere hangs over the thickest group
## and draws its blood upward. When full it falls as burning rain. See
## HangingBloodSun.
##
## Values read from the data file: damage (of each drop), cooldown, range,
## radius (how wide it drinks and rains), fill (the longest it drinks, in
## seconds), full_blood, drops and full_drops (how many fall from an empty
## and from a full sun).

const _GROUP_RADIUS: float = 4.0
## It never hangs closer to the player than this, or it would fill the view.
const _NEAREST: float = 7.5


func _activate() -> bool:
	var target: Vector3 = Targeting.densest(self, global_position, value("range", 15.0), _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	var sun: HangingBloodSun = HangingBloodSun.new()
	sun.radius = scaled_area(value("radius", 5.5))
	sun.fill_time = value("fill", 4.5)
	sun.full_blood = value("full_blood", 70.0)
	sun.drops = int(value("drops", 14.0))
	sun.full_drops = int(value("full_drops", 44.0))
	sun.wound_damage = value("damage") * player.stats.get_damage_multiplier(definition.school)
	sun.rain_hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	Level.of(self).add_child(sun)
	sun.rise(_move_away(target))
	return true


func _move_away(target: Vector3) -> Vector3:
	var gap: Vector3 = (target - global_position).slide(Vector3.UP)
	if gap.length() >= _NEAREST:
		return target
	var way: Vector3 = gap.normalized() if gap.length() > 2.0 else SkillAim.get_flat_direction(player)
	var horde: HordeSim = HordeSim.find(self)
	var place: Vector3 = global_position + way * _NEAREST
	if horde == null or not horde.nav.is_walkable_at(place):
		return target
	place.y = horde.nav.height_at(place)
	return place
