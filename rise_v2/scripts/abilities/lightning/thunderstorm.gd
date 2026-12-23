extends Ability
## Thunderstorm (Lightning). Calls a storm over the thickest group of
## enemies. It strikes beneath it again and again. The storm itself is a
## StormCloud.
##
## Values read from the data file: damage, cooldown, duration, radius,
## interval (seconds between strikes), burst (the radius of one strike),
## range, and
##   follow   1: the storm stays over the player
##   rod      enemies at a big one's feet that a strike on it also reaches
##   rain     seconds that enemies stay wet: arcs jump twice as far
##   wakes    1: opens over open graves and strikes them (Storm Legion)
##   below    strength of the bolts that come up under the second thickest
##            group (Storm Below)
##   hammer   strength of the last, huge bolt. 0 is off
##   answers  1: holds its strikes for the player's heavy blows (Call and
##            Answer, Galvanic Fist). See StormAnswer
##
## A standing Thunder Spear calls the storm to it. See LightningRods.

const _GROUP_RADIUS: float = 4.0


func _activate() -> bool:
	var reach: float = value("range", 14.0)
	var target: Vector3 = LightningRods.next(self, global_position)
	if not Targeting.found(target) and is_on("wakes"):
		target = _find_graves(reach, scaled_area(value("radius", 6.0)))
	if not Targeting.found(target):
		target = Targeting.densest(self, global_position, reach, _GROUP_RADIUS)
	if not Targeting.found(target):
		return false
	var cloud: StormCloud = StormCloud.new()
	cloud.radius = scaled_area(value("radius", 6.0))
	cloud.duration = value("duration", 4.0) * player.stats.get_duration_multiplier()
	cloud.interval = value("interval", 0.5)
	cloud.burst_radius = scaled_area(value("burst", 1.2))
	cloud.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 4.0)
	cloud.wakes = is_on("wakes")
	cloud.rod_targets = int(value("rod"))
	cloud.wet_time = value("rain") * player.stats.get_duration_multiplier()
	if value("hammer") > 0.0:
		cloud.hammer_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("hammer"), 16.0)
	if value("below") > 0.0:
		cloud.below = StormBelow.new()
		cloud.below.share = value("below")
		cloud.below.radius = cloud.radius
	if is_on("answers") and player.offense.double_share <= 0.0:
		cloud.answer = StormAnswer.new()
	if is_on("follow"):
		cloud.follow = player
		target = global_position
	Level.of(self).add_child(cloud)
	cloud.global_position = target
	return true


## The open grave with the most others around it.
func _find_graves(reach: float, radius: float) -> Vector3:
	var graves: Graves = Graves.find(self)
	var best: Vector3 = Targeting.NONE
	var most: int = 0
	if graves == null:
		return best
	for grave in graves.find_near(global_position, reach):
		var near: int = graves.find_near(grave.position, radius).size()
		if near > most:
			most = near
			best = grave.position
	return best
