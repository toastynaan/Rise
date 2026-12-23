extends ManualSkill
## Cloud Walk, the movement skill of both Ki classes. The player springs up
## and runs across the heads of the crowd. Ground attacks miss. Each enemy
## stepped on is knocked down. The landing is a heavy blow. With nobody below
## it is one long leap. Arrows and the leaps of bosses still hit.
##
## Values read from the data file: cooldown, time, speed, damage (of one
## step), land_damage, land_radius, force.

enum Phase { NONE, RUN, LEAP, FALL }

## Height of the player's feet over the floor: above the reach of the swarm.
const _HEIGHT: float = 1.85
const _CLIMB: float = 11.0
const _STEP_GAP: float = 0.14
const _STEP_REACH: float = 1.25
const _LOOK_AHEAD: float = 5.0
## The run ends after this long with nobody below.
const _EMPTY_TIME: float = 0.3
const _LEAP_UP: float = 11.0
const _LEAP_SPEED: float = 14.0
const _FALL_SPEED: float = 16.0
const _LONGEST_FALL: float = 2.0

var _phase: Phase = Phase.NONE
var _left: float = 0.0
var _empty: float = 0.0
var _step_wait: float = 0.0
var _way: Vector3 = Vector3.FORWARD
var _stepped: Dictionary = {}


func is_walking() -> bool:
	return _phase != Phase.NONE


func _on_pressed() -> void:
	if _phase != Phase.NONE:
		return
	_way = player.get_move_direction()
	_way = _way.normalized() if _way.length() > 0.1 else player.get_facing_direction()
	_stepped.clear()
	_empty = 0.0
	_step_wait = 0.0
	var here: Vector3 = player.global_position
	var ahead: Array[Foe] = LightningTargets.along(self, here, here + _way * _LOOK_AHEAD, 1.6, {})
	_phase = Phase.LEAP if ahead.is_empty() else Phase.RUN
	_left = value("time", 1.5) if _phase == Phase.RUN else _LONGEST_FALL
	EnemyAttacks.passes_under = true
	player.health.block_damage_for(0.2)
	KiFx.ring(self, here, 1.6)
	Sfx.play(&"dash")
	start_cooldown()


func _exit_tree() -> void:
	EnemyAttacks.passes_under = false


func ignores_crowd() -> bool:
	return _phase != Phase.NONE


func blocks_jump() -> bool:
	return _phase != Phase.NONE


func adjust_velocity(velocity: Vector3, on_floor: bool, delta: float) -> Vector3:
	if _phase == Phase.NONE:
		return velocity
	_left -= delta
	var steer: Vector3 = player.get_move_direction()
	if steer.length() > 0.1:
		_way = _way.lerp(steer.normalized(), minf(8.0 * delta, 1.0)).normalized()
	if _phase == Phase.RUN:
		return _run(delta)
	if _phase == Phase.LEAP:
		var up: float = _LEAP_UP if on_floor else velocity.y
		return Vector3(_way.x * _LEAP_SPEED, up, _way.z * _LEAP_SPEED)
	player.health.block_damage_for(0.15)
	return Vector3(_way.x * value("speed", 9.5), -_FALL_SPEED, _way.z * value("speed", 9.5))


func after_move(on_floor: bool) -> void:
	if _phase == Phase.LEAP and player.velocity.y < 0.0:
		_phase = Phase.FALL
	if _phase == Phase.FALL and (on_floor or _left <= 0.0):
		_phase = Phase.NONE
		EnemyAttacks.passes_under = false
		_land()


func _run(delta: float) -> Vector3:
	var horde: HordeSim = HordeSim.find(self)
	var place: Vector3 = player.global_position
	_step_on_heads(horde, delta)
	if _left <= 0.0 or _empty >= _EMPTY_TIME:
		_phase = Phase.FALL
		_left = _LONGEST_FALL
	var wanted: float = horde.nav.height_at(place) + _HEIGHT
	var up: float = clampf((wanted - place.y) * 12.0, -6.0, _CLIMB)
	return Vector3(_way.x * value("speed", 9.5), up, _way.z * value("speed", 9.5))


func _step_on_heads(horde: HordeSim, delta: float) -> void:
	_empty += delta
	_step_wait -= delta
	var place: Vector3 = player.global_position
	if not horde.query_circle(place, 2.2).is_empty():
		_empty = 0.0
	if _step_wait > 0.0:
		return
	var foe: Foe = LightningTargets.nearest(self, place + _way * 0.4, _STEP_REACH, _stepped)
	if foe == null:
		return
	_step_wait = _STEP_GAP
	_stepped[foe.get_key()] = true
	foe.strike(make_hit(HitInfo.Kind.BLUNT, value("damage"), 2.0), _way)
	if foe.get_index() != -1:
		KiFloor.knock_down(horde, foe.get_index(), 1.0)
	KiFx.ring(self, foe.get_position() + Vector3.UP * 1.6, 0.8)
	Sfx.play(&"impact", -8.0)


func _land() -> void:
	var place: Vector3 = player.global_position
	var radius: float = value("land_radius", 3.0) * player.stats.get_area_multiplier()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("land_damage", 24.0), value("force", 13.0))
	KiRules.find(self).open_blow(hit, place, _way)
	Hits.circle(self, place, radius, hit)
	player.health.block_damage_for(0.25)
	KiFx.ring(self, place, radius)
	DustClouds.puff(self, place, 1.0)
	GameEvents.camera_shake_requested.emit(0.35)
