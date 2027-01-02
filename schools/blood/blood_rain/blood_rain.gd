extends Ability
## Blood Rain: a pool of blood opens in the air over the thickest group and rains on
## it. Nothing in the school opens more wounds on more enemies.
##
##   blood_rain.tres    its numbers, upgrades and forms
##   rain_cloud.gd      one rain: whom it wounds, where it drifts
##   look/              the falling streaks
##
## Values read from the data file: damage (each second), cooldown, radius,
## duration, range, slips (1: enemies stumble in it), follows (1: Red Cloud), hard
## (Hard Rain: how much harder a hard drop hits than a second of rain), storm (1:
## each death in it makes it longer and wider).
##
## Its forms can all be on at the same time.

const _MOST_SMALL: int = 3
const _SMALL_SIZE: float = 0.6


## Extra projectiles are small clouds over others.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var reach: float = value("range", 15.0)
	var radius: float = scaled_area(value("radius", 2.8))
	var target: Vector3 = Targeting.densest(self, global_position, reach, radius)
	if not Targeting.found(target):
		return false
	_open(target, radius)
	var near: PackedInt32Array = HordeSim.find(self).query_circle(global_position, reach)
	for n in get_extra_count(_MOST_SMALL):
		if not near.is_empty():
			set_share(n, 0, _MOST_SMALL)
			_open(HordeSim.find(self).get_agent_position(near[randi() % near.size()]), radius * _SMALL_SIZE)
	shot_share = 1.0
	return true


func _open(target: Vector3, radius: float) -> void:
	var cloud: RainCloud = RainCloud.new()
	cloud.hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * RainCloud.WOUND_GAP, 0.0)
	cloud.radius = radius
	cloud.duration = value("duration", 4.0) * player.stats.get_duration_multiplier()
	cloud.slips = is_on("slips")
	cloud.follows = is_on("follows")
	cloud.grows = is_on("storm")
	if value("hard") > 0.0:
		cloud.hard_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("hard"), 2.0)
	target.y = HordeSim.find(self).nav.height_at(target)
	cloud.position = target
	Level.of(self).add_child(cloud)
