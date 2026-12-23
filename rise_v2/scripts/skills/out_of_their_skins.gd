extends ManualSkill
## Out of Their Skins, the Hollow Monk's skill. An open palm at everything
## within 6 m in front. Up to 12 normal enemies under half health die at once
## and leave their skeletons standing. The others are knocked down. Heavy
## enemies and bosses take a heavy blow and are Ruptured.
##
## Values read from the data file: cooldown, damage, reach, most, share (the
## health under which they die), down, status_time, status_power.

const _AHEAD: float = 0.25
const _TOUCHING: float = 1.2
const _CHEST: Vector3 = Vector3(0.0, 1.2, 0.0)


func _on_pressed() -> void:
	var rule: HollowFistRule = HollowFistRule.find(self)
	if rule == null:
		return
	var horde: HordeSim = HordeSim.find(self)
	var here: Vector3 = player.global_position
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var reach: float = value("reach", 6.0) * player.stats.get_area_multiplier()
	var blow: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 8.0)
	KiRules.find(self).open_blow(blow, here, way)
	# Only the heavy ones are Ruptured.
	var push: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * 0.4, 5.0)
	push.status = Status.Kind.NONE
	push.is_secondary = true
	var left: int = int(value("most", 12.0))
	for foe in _find(here, way, reach):
		var index: int = foe.get_index()
		var away: Vector3 = RiftSpots.flat(foe.get_position() - here).normalized()
		if index == -1 or horde.is_agent_heavy(index):
			foe.strike(blow, away)
			RuptureRules.find(self).rupture_foe(foe, value("status_time", 5.0), value("status_power", 20.0))
		elif left > 0 and foe.get_health_share() < value("share", 0.5):
			left -= 1
			_knock_out(foe, away, rule)
		else:
			foe.strike(push, away)
			if foe.is_alive():
				KiFloor.knock_down(horde, foe.get_index(), value("down", 1.2))
	_show(here, way, reach)
	start_cooldown()


## The nearest first.
func _find(here: Vector3, way: Vector3, reach: float) -> Array[Foe]:
	var found: Array[Foe] = []
	for foe in LightningTargets.around(self, here, reach):
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - here)
		if offset.length() < _TOUCHING or offset.normalized().dot(way) > _AHEAD:
			found.append(foe)
	found.sort_custom(func(a: Foe, b: Foe) -> bool:
		return a.get_position().distance_squared_to(here) < b.get_position().distance_squared_to(here))
	return found


func _knock_out(foe: Foe, away: Vector3, rule: HollowFistRule) -> void:
	var place: Vector3 = foe.get_position()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 15.0)
	hit.source = HollowFistRule.FROM_SKILL
	hit.execute_below = 1.0
	hit.lift = 0.35
	hit.is_secondary = true
	hit.status = Status.Kind.NONE
	foe.strike(hit, away)
	if not foe.is_alive():
		rule.raise_bones(place, away, false, HollowFistRule.SECONDS * player.stats.get_duration_multiplier())


func _show(here: Vector3, way: Vector3, reach: float) -> void:
	KiFx.palm(self, here + _CHEST + way * 1.6, way, 2.6)
	KiFx.burst(self, here, reach * 0.4, way, reach)
	GraveFlash.spawn(Level.of(self), here + way * reach * 0.5, reach * 0.6, 0.8)
	GameEvents.camera_shake_requested.emit(0.45)
	HitStop.stop(0.06)
	Sfx.play(&"blast", -2.0)
	Sfx.play(&"raise", -4.0)
