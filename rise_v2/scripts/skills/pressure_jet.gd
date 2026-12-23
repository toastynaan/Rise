extends ManualSkill
## Pressure Jet, the class skill of the Thermal Shock line. It sucks in the
## steam near the player and fires it as one scalding jet where the camera
## looks. More clouds make a longer, wider jet. The hiding place is gone
## afterwards. With no steam near, it makes one cloud where the player aims,
## and is ready again sooner. See SteamJet.
##
## Values read from the data file: cooldown, damage, reach (how far the steam
## comes from), clouds (the most it takes), length and width (half of it) for
## one cloud, more_length, more_width and more_damage (share) for each
## further one, range and cloud_radius (of the cloud it makes),
## make_cooldown (share of the cooldown that making a cloud costs).
##
## Traits of the class line:
##   long_breath          the jet leaves a cloud where it ends
##   elemental_cataclysm  a second later its whole path freezes

const _FORCE: float = 15.0


func _on_pressed() -> void:
	var clouds: SteamClouds = SteamClouds.find(self)
	var taken: Array[SteamCloud] = clouds.find_near(player.global_position, value("reach", 15.0))
	taken = taken.slice(0, int(value("clouds", 5.0)))
	start_cooldown()
	if taken.is_empty():
		_make_cloud()
		return
	var more: int = taken.size() - 1
	var jet: SteamJet = SteamJet.new()
	jet.player = player
	jet.length = value("length", 10.0) + value("more_length", 2.5) * more
	jet.half_width = (value("width", 1.3) + value("more_width", 0.35) * more) * player.stats.get_area_multiplier()
	jet.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * (1.0 + value("more_damage", 0.3) * more), _FORCE)
	jet.hit.throws = true
	jet.hit.lift = 0.3
	jet.hit.impact_damage = jet.hit.damage * 0.3
	jet.leaves_cloud = player.traits.has(&"long_breath")
	if player.traits.has(&"elemental_cataclysm"):
		jet.freeze_hit = _make_freeze()
	for cloud in taken:
		jet.sources.append(cloud.position)
		clouds.take(cloud)
	Level.of(self).add_child(jet)


func _make_cloud() -> void:
	var place: Vector3 = SkillAim.get_ground_point(player, value("range", 18.0))
	SteamClouds.lay(self, place, value("cloud_radius", 3.0) * player.stats.get_area_multiplier())
	SteamPuffs.burst(self, place, 3.0)
	Sfx.play(&"grasp", -6.0)
	_cooldown_left *= value("make_cooldown", 0.35)


func _make_freeze() -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, value("damage") * 0.4, 0.0, Schools.School.FROST)
	hit.source = &"elemental_cataclysm"
	player.offense.add_status(hit, Status.Kind.FROZEN, 2.5, 0.0)
	return hit
