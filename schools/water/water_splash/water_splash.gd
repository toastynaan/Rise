extends WaterMove
## Water Splash: a short, wide splash at the nearest enemy. It hurts everyone in front
## of the player and pushes them back.
##
##   water_splash.tres    its numbers, upgrades and forms
##   frost_breath.gd      what it becomes as ice: a breath of cold that lasts
##   look/                the breath, as it is painted
##
## Values read from the data file: damage, cooldown, reach, angle (radians to each
## side), force, behind (1: a second splash goes off behind the player), waves (how
## many splashes follow each other), throws (1: light enemies are thrown),
## breath (Frost Breath: seconds it blows), turns (1: the breath goes once around the
## player), bursts (1: whom it froze bursts at its end).

const _WAVE_GAP: float = 0.24
const _BEHIND_SHARE: float = 0.6
const _THROW_LIFT: float = 0.55
## What a breath deals in all, in splashes.
const _BREATH_SHARE: float = 1.9
## What each body that bursts deals with Cold Snap.
const _BURST_SHARE: float = 0.5
const _HEIGHT: float = 1.15
## From this half angle on it is a whole ring, and so much lower.
const _ALL_AROUND: float = 2.6
const _LOW: float = 0.55

## Splashes that are still to come: [seconds, share].
var _waiting: Array[Vector2] = []
var _way: Vector3 = Vector3.FORWARD


func _physics_process(delta: float) -> void:
	super(delta)
	for n in range(_waiting.size() - 1, -1, -1):
		_waiting[n].x -= delta
		if _waiting[n].x <= 0.0:
			shot_share = _waiting[n].y
			_waiting.remove_at(n)
			_splash_all()
			shot_share = 1.0


func _activate() -> bool:
	var reach: float = scaled_area(value("reach", 3.6))
	var target: Vector3 = Targeting.nearest(self, global_position, reach)
	if not Targeting.found(target):
		return false
	_way = get_way_to(target)
	if is_ice():
		_breathe(_way, reach)
		if is_on("behind"):
			shot_share *= _BEHIND_SHARE
			_breathe(-_way, reach)
			shot_share /= _BEHIND_SHARE
		return true
	_splash_all()
	for n in range(1, int(value("waves", 1.0))):
		_waiting.append(Vector2(n * _WAVE_GAP, shot_share))
	return true


func _splash_all() -> void:
	var reach: float = scaled_area(value("reach", 3.6))
	_splash(_way, reach, 1.0)
	if is_on("behind"):
		_splash(-_way, reach, _BEHIND_SHARE)
	Sfx.play(&"water_splash", -7.0)


func _splash(way: Vector3, reach: float, share: float) -> void:
	var half_angle: float = minf(value("angle", 0.6), PI)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * share, value("force", 7.0))
	if is_on("throws"):
		hit = make_throw(value("damage") * share, value("force", 7.0), _THROW_LIFT)
	Hits.arc(self, global_position, way, reach, half_angle, hit)
	_show(way, reach, half_angle)


## A curved wave dashes out and breaks. One that goes all around is a low one, or it
## would hide the fight.
func _show(way: Vector3, reach: float, half_angle: float) -> void:
	var tall: float = clampf(_HEIGHT * (0.7 + reach * 0.08), _HEIGHT * 0.8, _HEIGHT * 1.3)
	var place: Vector3 = global_position + way * 0.15
	var wide: float = half_angle + 0.12
	if half_angle > _ALL_AROUND:
		wide = PI
		tall *= _LOW
	WaterBreaker.dash(self, place, way, wide, reach, tall)
	var drops: ShedBatch = WaterShed.of(self).drops
	for n in roundi(20.0 + 14.0 * half_angle):
		var heading: Vector3 = way.rotated(Vector3.UP, randf_range(-half_angle, half_angle))
		drops.add(place + heading * reach * randf_range(0.2, 0.5) + Vector3.UP * tall * 0.6, heading * reach * randf_range(1.0, 2.6) + Vector3.UP * randf_range(1.0, 4.5), randf_range(0.018, 0.055), randf() * 0.08, global_position.y + 0.04)


func _breathe(way: Vector3, reach: float) -> void:
	var breath: FrostBreath = FrostBreath.new()
	breath.player = player
	breath.way = way
	breath.reach = reach * 1.15
	breath.half_angle = minf(value("angle", 0.6), 1.0)
	breath.seconds = value("breath", 1.3) * player.stats.get_duration_multiplier()
	breath.turns = is_on("turns")
	breath.bursts = is_on("bursts")
	breath.freeze_time = value("status_time", 2.0) * get_hold_scale()
	breath.hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * _BREATH_SHARE / breath.count_beats(), 0.0)
	breath.burst_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _BURST_SHARE, value("force", 7.0))
	Level.of(self).add_child(breath)
	Sfx.play(&"frost_breath", -7.0)
