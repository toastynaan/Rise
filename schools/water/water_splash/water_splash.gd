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
const _LOBE_GAP: float = 0.5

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


## Two rows of fat lobes, the far one taller. They fly outward and run into each other.
func _show(way: Vector3, reach: float, half_angle: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var lobes: WaterLobes = WaterLobes.of(self)
	var shed: WaterShed = WaterShed.of(self)
	for row in 2:
		var out: float = reach * (0.26 + 0.24 * row)
		var count: int = clampi(roundi(out * half_angle * 2.0 / _LOBE_GAP), 2, 20)
		for n in count:
			var side: float = lerpf(-1.0, 1.0, (n + randf_range(0.2, 0.8)) / count)
			var heading: Vector3 = way.rotated(Vector3.UP, side * half_angle)
			var foot: Vector3 = global_position + heading * out * randf_range(0.75, 1.2)
			if horde == null or not horde.nav.is_walkable_at(foot):
				continue
			foot.y = horde.nav.height_at(foot)
			var tall: float = (0.8 + 0.4 * row) * randf_range(0.65, 1.25) * (1.0 - 0.3 * side * side)
			lobes.add(foot, tall * randf_range(1.0, 1.4), tall, heading * randf_range(0.3, 0.7), 0.42, row * 0.03, WaterFx.climb(self, foot, heading * randf_range(4.5, 6.5)))
			shed.jets.add(foot + Vector3.UP * tall * 0.5, heading * randf_range(5.0, 11.0) + Vector3.UP * randf_range(1.0, 4.0), randf_range(0.035, 0.07), row * 0.03, foot.y + 0.04)
			for drop in 2:
				shed.drops.add(foot + Vector3.UP * tall * 0.6, heading * randf_range(3.0, 9.0) + Vector3.UP * randf_range(1.0, 5.0), randf_range(0.02, 0.05), row * 0.03, foot.y + 0.04)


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
