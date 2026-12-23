extends ManualSkill
## Dragon Rush, the Fist of the Sun's skill. The player drives a fist into the
## first enemy ahead and carries it through the crowd, with fire roaring out
## of its back. Nothing can hurt them on the way. The last punch lets it fly
## and throws a full cone. See DragonFistRule.
##
## A heavy enemy or a boss is not carried. The rush stops at it, and it takes
## the last punch.
##
## Values read from the data file: cooldown, damage (last punch), burn_damage
## (to those on the way), distance, speed, width, force.
##
## Traits handled here:
##   dragon_turns   it turns once to where the player looks and goes on
##   sun_dragon     the last punch is felt by every Burning enemy around

const _HOLD_AT: float = 1.25
const _CATCH: float = 1.5
const _BLOCKED: float = 0.3
const _TURN_DISTANCE: float = 9.0
const _SUN_REACH: float = 10.0
const _SUN_MOST: int = 12
const _FLAMES: int = 26
const _JET: float = 2.6

## Kept for tests.
var carried: Foe

var _left: float = 0.0
var _way: Vector3 = Vector3.FORWARD
var _last_place: Vector3
var _has_turned: bool = false
var _has_struck: bool = false
## Those it has run through, by Foe key.
var _struck: Dictionary = {}
var _horde: HordeSim


func is_rushing() -> bool:
	return _left > 0.0


func _on_pressed() -> void:
	_horde = HordeSim.find(self)
	if _horde == null or is_rushing():
		return
	_way = SkillAim.get_flat_direction(player)
	_left = value("distance", 12.0)
	_last_place = player.global_position
	_has_turned = false
	carried = null
	_struck.clear()
	FireFx.burst(self, player.global_position + _way * 1.4 + Vector3.UP, 0.9)
	Sfx.play(&"dash")
	Sfx.play(&"boss_roar", -14.0)
	start_cooldown()


func ignores_crowd() -> bool:
	return is_rushing()


func blocks_jump() -> bool:
	return is_rushing()


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if _has_struck:
		_has_struck = false
		return Vector3(0.0, velocity.y, 0.0)
	if not is_rushing():
		return velocity
	player.health.block_damage_for(0.3)
	(player.get_node("VisualRoot") as PlayerFacing).turn_toward(_way, delta * 3.0)
	return Vector3(_way.x * value("speed", 24.0), velocity.y, _way.z * value("speed", 24.0))


func after_move(_on_floor: bool) -> void:
	if not is_rushing():
		return
	var place: Vector3 = player.global_position
	var step: float = RiftSpots.flat_distance(place, _last_place)
	# A HitStop slows this too.
	var wanted: float = value("speed", 24.0) * get_physics_process_delta_time()
	_left -= wanted
	var front: Vector3 = place + _way * _HOLD_AT
	var big: Foe = _find_big(front)
	if big != null:
		_finish(big)
		return
	if carried == null or not carried.is_alive():
		_catch(front)
	_sweep(_last_place, front)
	if carried != null and carried.get_index() != -1:
		_horde.bodies.carry(carried.get_index(), front + Vector3.UP * 0.45, value("speed", 24.0) * 2.0)
	_last_place = place
	var is_blocked: bool = step < wanted * _BLOCKED or not _horde.nav.is_walkable_at(front)
	if _left <= 0.0 or is_blocked:
		_end_way()


## Where the way ends it turns once, with The Dragon Turns.
func _end_way() -> void:
	if not player.traits.has(&"dragon_turns") or _has_turned:
		_finish(carried)
		return
	_has_turned = true
	_way = SkillAim.get_flat_direction(player)
	_left = _TURN_DISTANCE
	_struck.clear()
	FireFx.ring(self, player.global_position, 2.6)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"dash")


func _catch(front: Vector3) -> void:
	carried = null
	for foe in LightningTargets.around(self, front, _CATCH):
		if foe.get_boss() == null and not _horde.is_agent_heavy(foe.get_index()):
			carried = foe
			_horde.status.burn.ignite(foe.get_index(), 4.0, value("status_power", 6.0), definition.id)
			KiFx.punch(self, player.global_position + Vector3.UP * 1.2, front + Vector3.UP * 1.2, 1.4, true)
			Sfx.play(&"impact", -4.0)
			HitStop.stop(0.03)
			return


func _find_big(front: Vector3) -> Foe:
	for foe in LightningTargets.around(self, front, 0.9):
		if foe.get_boss() != null or _horde.is_agent_heavy(foe.get_index()):
			return foe
	return null


func _sweep(from: Vector3, front: Vector3) -> void:
	if carried != null:
		_struck[carried.get_key()] = true
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("burn_damage", 26.0), value("force", 20.0) * 0.7)
	hit.is_secondary = true
	var side: Vector3 = _way.cross(Vector3.UP)
	for foe in LightningTargets.along(self, from, front + _way * _JET * 0.6, value("width", 1.7) * player.stats.get_area_multiplier(), _struck):
		# Out of the lane to both sides, so that nobody lands on the camera.
		var which: float = signf(side.dot(foe.get_position() - from))
		foe.strike(hit, (side * (which if which != 0.0 else 1.0) + _way * 0.3).normalized())


func _finish(foe: Foe) -> void:
	_left = 0.0
	_has_struck = true
	var rule: DragonFistRule = DragonFistRule.find(self)
	var place: Vector3 = player.global_position
	KiFx.ring(self, place, 2.0)
	GameEvents.camera_shake_requested.emit(0.45)
	Sfx.play(&"blast", -2.0)
	if rule == null or rule.horde == null:
		return
	if foe != null and foe.is_alive():
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 20.0))
		hit.throws = true
		rule.fill(foe)
		KiRules.find(self).open_blow(hit, place, _way)
		KiFx.punch(self, place + Vector3.UP * 1.2, foe.get_position() + Vector3.UP * 1.2, 2.0, true)
		if foe.get_index() != -1:
			_horde.bodies.let_go(foe.get_index())
		foe.strike(hit, _way)
		HitStop.stop(0.06)
	else:
		# Its bearer burned up on the way. The fire goes on without it.
		rule.throw_cone(place + _way * _HOLD_AT, _way, value("distance", 12.0))
	if player.traits.has(&"sun_dragon"):
		_share_punch(rule, foe)


## One Breath. Every fire around leaves the same way.
func _share_punch(rule: DragonFistRule, struck: Foe) -> void:
	var skip: Dictionary = {}
	if struck != null:
		skip[struck.get_key()] = true
	for n in _SUN_MOST:
		var foe: Foe = FlyingDragon.find_burning(self, player.global_position, _SUN_REACH, skip)
		if foe == null:
			return
		skip[foe.get_key()] = true
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * 0.5, 6.0)
		hit.is_secondary = true
		rule.empty(foe, _way)
		foe.strike(hit, _way)
		KiFx.palm(self, foe.get_position() + Vector3.UP * 1.25 - _way * 0.4, _way, 0.8)


func _process(_delta: float) -> void:
	if not is_rushing():
		return
	var fire: DragonFire = DragonFire.of(self)
	var from: Vector3 = player.get_global_transform_interpolated().origin + _way * (_HOLD_AT + 0.25)
	var side: Vector3 = _way.cross(Vector3.UP)
	for n in _FLAMES:
		var ahead: float = randf()
		var place: Vector3 = from + _way * ahead * _JET + side * randf_range(-1.0, 1.0) * (0.2 + ahead * 0.9)
		fire.add(place + Vector3.UP * randf_range(0.2, 0.9), 0.75, 1.1, n * 2.3, 1.2)
	FireLights.offer(self, from + _way, 1.6)
