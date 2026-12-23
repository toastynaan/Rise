extends ManualSkill
## Second Heart, the Crimson Fist's skill. The player punches the toughest
## enemy in reach, a heavy blow. For six seconds its heart beats in time with
## the player's, and every beat comes from both. It works on bosses. See
## HeartInFoe and HeartbeatRule.
##
## Values read from the data file: cooldown, damage, range, time, force.
##
## Traits handled here:
##   passed_on       when the enemy dies the heart leaps into the next
##   last_heartbeat  at the end both hearts beat once more, very wide, and
##                   burst every wound they reach

const _LAST_REACH: float = 9.0
const _LAST_DAMAGE: float = 24.0
const _CHEST: Vector3 = Vector3(0.0, 1.2, 0.0)


func _on_pressed() -> void:
	var rule: HeartbeatRule = HeartbeatRule.find(self)
	var foe: Foe = LightningTargets.toughest(self, player.global_position, value("range", 6.0))
	if rule == null or rule.horde == null or foe == null:
		return
	if is_instance_valid(rule.second):
		rule.second.queue_free()
	_plant(rule, foe)
	_punch(foe)
	rule.beat_now()
	start_cooldown()


func _plant(rule: HeartbeatRule, foe: Foe) -> void:
	var heart: HeartInFoe = HeartInFoe.new()
	heart.rule = rule
	heart.foe = foe
	heart.time_left = value("time", 6.0) * player.stats.get_duration_multiplier()
	heart.leaps = player.traits.has(&"passed_on")
	if player.traits.has(&"last_heartbeat"):
		heart.on_end = _beat_last
	rule.second = heart
	Level.of(self).add_child(heart)


func _punch(foe: Foe) -> void:
	var place: Vector3 = foe.get_position()
	var way: Vector3 = RiftSpots.flat(place - player.global_position).normalized()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 9.0))
	KiRules.find(self).open_blow(hit, player.global_position, way)
	KiFx.punch(self, player.global_position + _CHEST, place + _CHEST, 2.0, true)
	BloodFx.tendril(self, place + _CHEST, player.global_position + _CHEST, 0.14)
	BloodFx.spray(self, place + _CHEST, way, 1.4)
	foe.strike(hit, way)
	HitStop.stop(0.05)


func _beat_last(place: Vector3) -> void:
	for from: Vector3 in [player.global_position, place]:
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, _LAST_DAMAGE, 7.0)
		hit.source = &"last_heartbeat"
		hit.bursts_wounds = true
		BloodRingWave.release(player, from, _LAST_REACH * player.stats.get_area_multiplier(), hit)
	GameEvents.camera_shake_requested.emit(0.6)
	HitStop.stop(0.06)
	Sfx.play(&"blast", -2.0)
