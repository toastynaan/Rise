extends Ability
## Cinder Spray: a cone of burning cinders at whoever comes too close, like the
## shot of a shotgun. Up close it hits with full force, at its edge with half.
##
##   cinder_spray.tres       its numbers, upgrades and forms
##   cinder_spray_look.gd    how a spray and the stream look
##
## Values read from the data file: damage, cooldown, range, angle (half the
## cone, in radians), force, slag (Hot Slag: seconds its cinders burn on the
## ground), blank (Point Blank: how much harder it hits up close), behind (1:
## Both Barrels, a second spray to the rear), stream (Furnace Mouth: every so
## many sprays one is a stream).
##
## Its forms can all be on at the same time.

## Up to this share of its range it hits with full force.
const _CLOSE: float = 0.5
const _EDGE_SHARE: float = 0.5
## Point Blank counts up to this far, in meters.
const _BLANK_REACH: float = 2.6
## Whoever stands this close is hit, whatever the angle.
const _CORE: float = 0.9
const _BEHIND_AFTER: float = 0.13
const _SLAG_SHARE: float = 0.15
const _SLAG_RADIUS: float = 0.7
const _SLAG_PATCHES: int = 3
## The stream: how long it burns, how often it hits, with what share of the
## damage, and how fast it turns after the player, in radians a second.
const _STREAM_TIME: float = 1.5
const _STREAM_BEAT: float = 0.15
const _STREAM_SHARE: float = 0.3
const _STREAM_TURN: float = 7.0
const _STREAM_RANGE: float = 1.25

var _way: Vector3 = Vector3.FORWARD
var _behind_wait: float = 0.0
var _behind_share: float = 1.0
var _fired: int = 0
var _stream_left: float = 0.0
var _beat_wait: float = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if _behind_wait > 0.0:
		_behind_wait -= delta
		if _behind_wait <= 0.0:
			shot_share = _behind_share
			_spray(-_way)
			shot_share = 1.0
	if _stream_left > 0.0:
		_stream_left -= delta
		_pour(delta)


func _activate() -> bool:
	# While the stream burns, it is the spray.
	if _stream_left > 0.0:
		return false
	var target: Vector3 = Targeting.nearest_touching(self, global_position, _get_range())
	if not Targeting.found(target):
		return false
	var way: Vector3 = (target - global_position).slide(Vector3.UP)
	if way.length_squared() < 0.01:
		way = player.get_facing_direction()
	_way = way.normalized()
	_fired += 1
	if value("stream") > 0.0 and _fired % int(value("stream")) == 0:
		_stream_left = _STREAM_TIME * player.stats.get_duration_multiplier()
		_beat_wait = 0.0
		Sfx.play(&"fire_breath", -6.0)
		return true
	_spray(_way)
	if is_on("behind"):
		_behind_wait = _BEHIND_AFTER
		_behind_share = shot_share
	return true


func _get_range() -> float:
	return scaled_area(value("range", 5.5))


func _spray(way: Vector3) -> void:
	var reach: float = _get_range()
	var near: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 9.0))
	var blank: HitInfo = near
	if value("blank") > 0.0:
		blank = make_hit(HitInfo.Kind.BLUNT, value("damage") * (1.0 + value("blank")), value("force", 9.0) * 1.6)
		blank.throws = true
		blank.lift = 0.8
		blank.impact_damage = blank.damage * 0.25
	var far: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _EDGE_SHARE, value("force", 9.0) * 0.5)
	_strike(way, reach, value("angle", 0.42), func(distance: float) -> HitInfo:
		if distance <= _BLANK_REACH:
			return blank
		return near if distance <= reach * _CLOSE else far)
	CinderSprayLook.spray(self, way, reach, value("angle", 0.42))
	if value("slag") > 0.0:
		_drop_slag(way, reach)
	GameEvents.camera_shake_requested.emit(0.05)
	Sfx.play(&"blast", -11.0)


## Hits everyone in the cone. `pick` gives the hit for a distance.
func _strike(way: Vector3, reach: float, half_angle: float, pick: Callable) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		for index in horde.query_circle(global_position, reach):
			var gap: Vector3 = (horde.agents.positions[index] - global_position).slide(Vector3.UP)
			if gap.length() < _CORE or gap.angle_to(way) <= half_angle:
				horde.damage_agent(index, pick.call(gap.length()), gap.normalized())
	for boss in Hits.get_big_enemies(self):
		var gap: Vector3 = (boss.global_position - global_position).slide(Vector3.UP)
		var distance: float = maxf(gap.length() - boss.radius, 0.0)
		if distance <= reach and (distance < _CORE or gap.angle_to(way) <= half_angle + boss.radius / gap.length()):
			boss.take_hit(pick.call(distance), gap.normalized())


## Hot Slag. Cinders that go on burning where they land.
func _drop_slag(way: Vector3, reach: float) -> void:
	var hit: HitInfo = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * _SLAG_SHARE, 0.0)
	var seconds: float = value("slag") * player.stats.get_duration_multiplier()
	for n in _SLAG_PATCHES:
		var aside: float = (n - (_SLAG_PATCHES - 1) * 0.5) * value("angle", 0.42) * 0.75
		var place: Vector3 = global_position + way.rotated(Vector3.UP, aside) * reach * randf_range(0.6, 0.9)
		var patch: FirePatch = FirePatches.light(self, place, _SLAG_RADIUS, seconds, hit)
		if patch != null:
			patch.is_extra = shot_share < 1.0


## Furnace Mouth. A stream of fire where the player runs.
func _pour(delta: float) -> void:
	var goal: Vector3 = player.get_facing_direction()
	_way = _way.rotated(Vector3.UP, clampf(_way.signed_angle_to(goal, Vector3.UP), -_STREAM_TURN * delta, _STREAM_TURN * delta)).normalized()
	var reach: float = _get_range() * _STREAM_RANGE
	CinderSprayLook.pour(self, _way, reach, value("angle", 0.42) * 0.7, delta)
	_beat_wait -= delta
	if _beat_wait > 0.0:
		return
	_beat_wait = _STREAM_BEAT
	var hit: HitInfo = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * _STREAM_SHARE, 2.5)
	_strike(_way, reach, value("angle", 0.42) * 0.7, func(_distance: float) -> HitInfo: return hit)
