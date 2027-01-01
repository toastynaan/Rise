extends ManualSkill
## Wrong Target, the class skill of the Riftguard (Misdirection). The player
## vanishes and steps out behind the enemy they aim at. Everyone who stood
## around them finishes the swing, and all of those blows land on that enemy.
## A boss takes at most a small share of its health. See RiftBlows.
##
## Values read from the data file: cooldown, range, damage (of one blow),
## radius, most, boss_share, status_time, status_power.

const _CONE: float = 0.8
const _HEAVY_BONUS: float = 0.12
const _BOSS_BONUS: float = 0.18
const _BEHIND: float = 1.8
const _FIRST: float = 0.12
const _GAP: float = 0.035
const _GRACE: float = 0.35


func _on_pressed() -> void:
	var target: Foe = _find_aimed()
	if target == null:
		return
	var horde: HordeSim = HordeSim.find(self)
	var from: Vector3 = player.global_position
	var there: Vector3 = target.get_position()
	var way: Vector3 = RiftSpots.flat(there - from).normalized()
	var edge: float = target.get_boss().radius if target.get_boss() != null else 0.4
	var goal: Vector3 = RiftSpots.find_open(horde, there + way * (edge + _BEHIND), 3.0)
	if not goal.is_finite() or not horde.nav.is_walkable_at(goal):
		return
	start_cooldown()
	_swing(target, from)
	player.health.block_damage_for(_GRACE)
	player.global_position = goal
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	VoidFx.implode(self, from, value("radius", 4.0))
	SpaceTear.open(self, from + Vector3.UP * 1.1, way, 2.2, 0.15)
	SpaceTear.open(self, goal + Vector3.UP * 1.1, way, 2.2, 0.15)
	VoidFx.ring(self, goal, 2.0)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"dash")


## The nearest to the middle of the view. The tougher ones are easier to aim
## at.
func _find_aimed() -> Foe:
	var here: Vector3 = player.global_position
	var aim: Vector3 = SkillAim.get_flat_direction(player)
	var horde: HordeSim = HordeSim.find(self)
	var best: Foe = null
	var best_score: float = _CONE
	for foe in LightningTargets.around(self, here, value("range", 25.0)):
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - here)
		var score: float = offset.normalized().dot(aim)
		if score < _CONE or not horde.is_reachable(foe.get_position()):
			continue
		if foe.get_boss() != null:
			score += _BOSS_BONUS
		elif horde.is_agent_heavy(foe.get_index()):
			score += _HEAVY_BONUS
		if score > best_score:
			best_score = score
			best = foe
	return best


func _swing(target: Foe, from: Vector3) -> void:
	var blows: RiftBlows = RiftBlows.of(self)
	var swingers: Array[Foe] = []
	for foe in LightningTargets.around(self, from, value("radius", 4.0) * player.stats.get_area_multiplier()):
		if foe.get_key() != target.get_key() and swingers.size() < int(value("most", 20.0)):
			swingers.append(foe)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 2.0)
	hit.is_secondary = true
	for n in swingers.size():
		var one: RiftBlows.Blow = blows.land(target, swingers[n].get_position(), hit, _FIRST + n * _GAP)
		if one != null and target.get_boss() != null:
			one.most = target.get_boss().health.max_health * value("boss_share", 0.05) / swingers.size()
