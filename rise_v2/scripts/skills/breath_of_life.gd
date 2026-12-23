extends ManualSkill
## Breath of Life, the Galvanist's skill. One huge bolt where the player
## aims. Up to eight normal enemies it kills sit up and fight as Galvanized
## passing dead. Every grave near is woken with them, past the usual limit,
## and every summon near is Galvanized.
##
## Values read from the data file: cooldown, damage, range, radius, wake
## (reach for graves and summons), bodies, time (seconds the risen fight),
## status_time, status_power.
##
## Traits handled here:
##   the_storm_that_wakes   a storm goes with the player for eight seconds.
##                          See WakingSky

const _SIZE: float = 2.2
const _WALL_FORCE: float = 16.0
const _STORM_SHARE: float = 0.6
const _STORM_TIME: float = 8.0


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return
	var place: Vector3 = SkillAim.get_ground_point(player, value("range", 20.0))
	var radius: float = value("radius", 3.2) * player.stats.get_area_multiplier()
	var seconds: float = value("time", 8.0) * player.stats.get_duration_multiplier()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 5.0)
	LightningFx.strike(self, place, radius, _SIZE)
	Destruction.blast(get_tree(), place, radius, _WALL_FORCE)
	Breath.strike(self, place, radius, hit, int(value("bodies", 8.0)), seconds)
	_wake_all(place, value("wake", 6.0), seconds)
	if player.traits.has(&"the_storm_that_wakes"):
		var sky: WakingSky = WakingSky.new()
		sky.player = player
		sky.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _STORM_SHARE, 3.0)
		sky.time_left = _STORM_TIME * player.stats.get_duration_multiplier()
		Level.of(self).add_child(sky)
	DustClouds.puff(self, place + Vector3.UP * 0.4, 2.2, Color(0.3, 0.29, 0.33, 0.35))
	GameEvents.camera_shake_requested.emit(0.55)
	Sfx.play(&"blast", -2.0)
	start_cooldown()


func _wake_all(place: Vector3, reach: float, seconds: float) -> void:
	var rule: StormLegionRule = StormLegionRule.of(self)
	var army: ArmySim = ArmySim.find(self)
	if rule == null or army == null:
		return
	rule.wake_near(place, reach)
	for summon in army.summons:
		if summon.is_up() and summon.position.distance_to(place) <= reach:
			rule.galvanized.charge(summon, seconds)
			LightningBolts.draw(self, place + Vector3.UP * 0.3, summon.position + Vector3.UP * 1.2, 0.3, 0.3, 0.7, LightningBolts.COLD)
