extends ManualSkill
## Home Run, the Rebound Fighter's skill. After half a second of winding up
## the player hits the nearest enemy where the camera looks. A light one flies
## through everything and bounces off up to six walls. A heavy enemy or boss
## takes the whole blow, and the light enemies behind it are thrown instead.
##
## Values read from the data file: cooldown, damage, reach, wind_up, width
## (half width of the flight), bounces, throw_force, throw_reach.

const _AHEAD: float = 0.2
const _GRACE: float = 0.3
const _LANE_SHARE: float = 0.45
const _MOST_THROWN: int = 14
const _CHEST: Vector3 = Vector3(0.0, 1.2, 0.0)

var _left: float = 0.0
var _is_winding: bool = false
var _fist: MeshInstance3D


func is_winding() -> bool:
	return _is_winding


func _on_pressed() -> void:
	if _is_winding or ReboundRule.find(self) == null:
		return
	_is_winding = true
	_left = value("wind_up", 0.5)
	_fist = SoulLook.show(KiLook.fist(), KiLook.ghost(0.8))
	_fist.top_level = true
	add_child(_fist)
	start_cooldown()
	Sfx.play(&"grasp", -5.0)


func adjust_velocity(velocity: Vector3, _on_floor: bool, _delta: float) -> Vector3:
	if _is_winding:
		return Vector3(velocity.x * 0.35, velocity.y, velocity.z * 0.35)
	return velocity


func after_move(_on_floor: bool) -> void:
	if not _is_winding:
		return
	_left -= get_physics_process_delta_time()
	player.health.block_damage_for(_GRACE)
	var way: Vector3 = SkillAim.get_flat_direction(player)
	var share: float = 1.0 - clampf(_left / value("wind_up", 0.5), 0.0, 1.0)
	var side: Vector3 = way.cross(Vector3.UP)
	_fist.global_transform = SoulLook.aim(player.global_position + _CHEST - way * (0.4 + share) + side * 0.7, way, Vector3.ONE * (0.6 + share * 1.6))
	if _left <= 0.0:
		_is_winding = false
		_fist.queue_free()
		_strike(way)


func _strike(way: Vector3) -> void:
	var here: Vector3 = player.global_position
	KiFx.punch(self, here + _CHEST, here + _CHEST + way * 3.5, 2.6, true)
	var foe: Foe = _find(way)
	if foe == null:
		Sfx.play(&"dash", -4.0)
		return
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 6.0)
	hit.source = ReboundRule.HOME_RUN
	KiRules.find(self).open_blow(hit, here, way)
	var index: int = foe.get_index()
	if index != -1 and not HordeSim.find(self).is_agent_heavy(index):
		_send_flying(index, hit, way)
	else:
		foe.strike(hit, way)
		_throw_behind(foe, way)
	GameEvents.camera_shake_requested.emit(0.6)
	HitStop.stop(0.09)
	Sfx.play(&"blast")


## The nearest ahead, in a half circle.
func _find(way: Vector3) -> Foe:
	var here: Vector3 = player.global_position
	var best: Foe = null
	var best_distance: float = INF
	for foe in LightningTargets.around(self, here, value("reach", 5.0) * player.stats.get_area_multiplier()):
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - here)
		if offset.length() < best_distance and offset.normalized().dot(way) > _AHEAD:
			best_distance = offset.length()
			best = foe
	return best


func _send_flying(index: int, hit: HitInfo, way: Vector3) -> void:
	var rally: ReboundRule = ReboundRule.find(self)
	var ball: ReboundBall = rally.launch(index, way)
	var lane: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _LANE_SHARE, value("throw_force", 13.0))
	lane.throws = true
	lane.lift = 0.45
	lane.impact_damage = lane.damage * 0.3
	if ball != null:
		rally.drive(ball, lane, value("width", 1.4) * player.stats.get_area_multiplier(), int(value("bounces", 6.0)))
		ball.way = way
	HordeSim.find(self).damage_agent(index, hit, way)


func _throw_behind(foe: Foe, way: Vector3) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var from: Vector3 = foe.get_position()
	var thrown: int = 0
	for index in horde.query_circle(from + way * value("throw_reach", 5.0) * 0.6, value("throw_reach", 5.0)):
		var offset: Vector3 = RiftSpots.flat(horde.agents.positions[index] - from)
		if horde.is_agent_heavy(index) or offset.dot(way) < 0.0 or thrown >= _MOST_THROWN:
			continue
		thrown += 1
		var push: Vector3 = (way + offset.normalized() * 0.5).normalized() * value("throw_force", 13.0)
		horde.bodies.force.throw(index, push + Vector3.UP * 6.0, value("damage") * 0.3, definition.id)
	ForceFx.burst(self, from, 3.0)
