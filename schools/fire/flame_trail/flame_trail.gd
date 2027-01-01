extends Ability
## Flame Trail: running leaves round fires behind the player, one after the
## other. Each is a circle of flames over a little soot.
## It has no cooldown: it draws as long as the player runs. An extra projectile
## is one more row of them beside it.
##
##   flame_trail.tres   its numbers, upgrades and forms
##   trail_loop.gd      notices when the trail closes into a loop
##   shared/round_fires.gd    how the circles look
##
## The circles are FirePatches, like all burning floor.
##
## Its forms can all be on at the same time.
##
## Values read from the data file: damage (each half second), duration,
## width (radius of a circle), flares (1: a landing makes it flare up),
## flare (how much further it reaches then, in meters), foe_trails (1: burning enemies
## leave a short trail too), loop (1: a closed loop erupts), cataclysm
## (radius of the fire around the player, 0 for none), rail (1: Live Rail, a
## Plasma transformation: a beam joins the player to the end of the trail),
## distant (1: Distant Footsteps, a Riftfire transformation: see DistantSteps).

## Meters between two circles, in their own radius, and never more than the
## second number.
const _STEP: float = 1.9
const _LONGEST_STEP: float = 2.4
## The way the player ran is written down more often, to find closed loops.
const _PATH_STEP: float = 0.85
const _MIN_SPEED: float = 2.0
const _MIN_FALL: float = 0.6
const _FLARE_SHARE: float = 2.5
const _FLARE_FORCE: float = 6.0
const _FOE_BEAT: float = 0.3
const _FOE_COUNT: int = 3
const _FOE_RANGE: float = 14.0
const _MAX_FOE_PATCHES: int = 18
const _FOE_TIME: float = 1.3
const _FOE_WIDTH: float = 0.6
const _LOOP_SHARE: float = 6.0
const _PILLAR_SHARE: float = 14.0
## Trails beside the first, and how far apart they run, in widths.
const _MOST_BESIDE: int = 4
const _BESIDE_GAP: float = 2.0
const _RAIL_FEWEST: int = 4
const _RAIL_HEIGHT: float = 0.9
const _RAIL_FOLLOW: float = 10.0
const _RAIL_TIME: float = 0.3

var _last_place: Vector3 = Vector3.INF
var _last_point: Vector3 = Vector3.INF
var _trail: Array[FirePatch] = []
var _foe_patches: Array[FirePatch] = []
var _foe_wait: float = 0.0
var _peak: float = 0.0
var _was_on_floor: bool = true
var _path: TrailLoop = TrailLoop.new()
## The fire that follows the player with Walking Cataclysm.
var _aura: FirePatch
## The beam of Live Rail, and where it ends.
var _rail: PlasmaBeam
var _rail_end: Vector3


func _exit_tree() -> void:
	if _aura != null:
		_aura.die_down()


## It never waits, so the HUD shows it as ready.
func get_cooldown_ratio() -> float:
	return 0.0


func get_trail() -> Array[FirePatch]:
	return _trail


func _physics_process(delta: float) -> void:
	_trail = _trail.filter(func(patch: FirePatch) -> bool: return patch.is_burning())
	_draw_trail()
	_watch_landing()
	if is_on("rail"):
		_draw_rail(delta)
	if is_on("foe_trails"):
		_draw_foe_trails(delta)
	if value("cataclysm", 0.0) > 0.0:
		_carry_aura()


func _get_seconds() -> float:
	return value("duration", 2.0) * player.stats.get_duration_multiplier()


func _draw_trail() -> void:
	var place: Vector3 = player.global_position
	if not player.is_on_floor() or player.get_horizontal_speed() < _MIN_SPEED:
		return
	if is_on("loop"):
		_watch_loop(place)
	var step: float = minf(scaled_area(value("width", 0.95)) * _STEP, _LONGEST_STEP)
	if _last_place.is_finite() and place.distance_to(_last_place) < step:
		return
	_last_place = place
	var patch: FirePatch = _light(place)
	_draw_beside(place)
	if patch != null and is_on("distant"):
		DistantSteps.draw(self, place, patch)


func _watch_loop(place: Vector3) -> void:
	if _last_point.is_finite() and place.distance_to(_last_point) < _PATH_STEP:
		return
	_last_point = place
	var loop: PackedVector2Array = _path.add(place, _get_seconds())
	if not loop.is_empty():
		_close_loop(loop)


## Sets the floor on fire. Null where there is none.
func _light(place: Vector3) -> FirePatch:
	var hit: HitInfo = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	var patch: FirePatch = FirePatches.light(self, place, scaled_area(value("width", 0.95)), _get_seconds(), hit, FirePatch.Look.ROUND)
	if patch != null:
		patch.is_extra = shot_share < 1.0
		_trail.append(patch)
	return patch


## The extra trails, on both sides in turns.
func _draw_beside(place: Vector3) -> void:
	var side: Vector3 = player.velocity.slide(Vector3.UP).normalized().cross(Vector3.UP)
	var gap: float = scaled_area(value("width", 0.95)) * _BESIDE_GAP
	for n in range(1, 1 + get_extra_count(_MOST_BESIDE)):
		set_share(n, 1, _MOST_BESIDE)
		_light(place + side * get_fan_place(n, 1) * gap)
	shot_share = 1.0


## Live Rail. Run in a curve and it cuts across the inside of the bend.
func _draw_rail(delta: float) -> void:
	var plasma: PlasmaRule = PlasmaRule.find(self)
	if plasma == null or _trail.size() < _RAIL_FEWEST:
		_rail = null
		return
	var goal: Vector3 = _trail[0].position + Vector3.UP * _RAIL_HEIGHT
	if _rail == null:
		_rail_end = goal
	_rail_end = _rail_end.lerp(goal, minf(_RAIL_FOLLOW * delta, 1.0))
	if _rail == null or _rail not in plasma.beams:
		_rail = plasma.join(plasma.find_hand, _find_rail_end, _RAIL_TIME)
	if _rail != null:
		_rail.keeps = 0
		_rail.time_left = _RAIL_TIME


func _find_rail_end() -> Vector3:
	return _rail_end


## A landing from a jump makes the whole trail leap up.
func _watch_landing() -> void:
	var on_floor: bool = player.is_on_floor()
	var height: float = player.global_position.y
	if on_floor and not _was_on_floor and is_on("flares") and _peak - height >= _MIN_FALL:
		_flare_up()
	_was_on_floor = on_floor
	_peak = height if on_floor else maxf(_peak, height)


func _flare_up() -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _FLARE_SHARE, _FLARE_FORCE)
	var reach: float = scaled_area(value("width", 0.95) + value("flare"))
	# One hit for each enemy, however many flames it stands beside.
	var burned: CutOnce = CutOnce.new()
	for patch in _trail:
		patch.flare_up()
		burned.strip(self, patch.position, patch.position, reach, hit, Vector3.ZERO)
	if not _trail.is_empty():
		FireFx.ring(self, player.global_position, reach * 2.0)
		Sfx.play(&"blast", -10.0)


## Burning enemies on the move leave small flames of their own.
func _draw_foe_trails(delta: float) -> void:
	_foe_wait -= delta
	if _foe_wait > 0.0:
		return
	_foe_wait = _FOE_BEAT
	_foe_patches = _foe_patches.filter(func(patch: FirePatch) -> bool: return patch.is_burning())
	var burn: BurnRules = BurnRules.find(self)
	if burn == null:
		return
	var near: PackedInt32Array = burn.find_near(global_position, _FOE_RANGE)
	var hit: HitInfo = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * 0.5, 0.0)
	for n in mini(_FOE_COUNT, near.size()):
		if _foe_patches.size() >= _MAX_FOE_PATCHES:
			return
		var place: Vector3 = HordeSim.find(self).get_agent_position(near[randi() % near.size()])
		var patch: FirePatch = FirePatches.light(self, place, _FOE_WIDTH, _FOE_TIME, hit, FirePatch.Look.ROUND)
		if patch != null:
			_foe_patches.append(patch)


func _close_loop(loop: PackedVector2Array) -> void:
	_erupt(loop)
	if is_on("distant"):
		var far_loop: PackedVector2Array = DistantSteps.move_loop(self, loop)
		if not far_loop.is_empty():
			_erupt(far_loop)
	for patch in _trail:
		patch.flare_up()


func _erupt(loop: PackedVector2Array) -> void:
	var eruption: LoopEruption = LoopEruption.new()
	eruption.loop = loop
	eruption.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _LOOP_SHARE, 5.0)
	if value("cataclysm", 0.0) > 0.0:
		eruption.pillar_hit = func() -> HitInfo: return make_hit(HitInfo.Kind.BLUNT, value("damage") * _PILLAR_SHARE, 0.0)
	eruption.erupt(self, player.global_position.y)


## Walking Cataclysm. One wide fire that goes where the player goes.
func _carry_aura() -> void:
	var radius: float = scaled_area(value("cataclysm"))
	if _aura == null or not _aura.is_burning():
		_aura = FirePatches.light(self, player.global_position, radius, 1.0, make_lasting_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0))
		if _aura == null:
			return
		# Low flames, or the player could not see the way ahead.
		_aura.flame_height = 0.45
		_aura.is_carried = true
	_aura.radius = radius
	_aura.time_left = 1.0
	var horde: HordeSim = HordeSim.find(self)
	var place: Vector3 = player.global_position
	if horde.nav.is_walkable_at(place):
		_aura.position = Vector3(place.x, horde.nav.height_at(place), place.z)
