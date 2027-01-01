extends Ability
## Severing Slash (Blade). One wide sweep that races round the swordsman and
## cuts everyone within reach. The first move of the school.
##
##   severing_slash.tres   its numbers, upgrades and forms
##   severing_sweep.gd     one sweep: whom it cuts, and when
##   look/                 what it looks like
##
## Values read from the data file: damage, cooldown, reach (meters), slashes (how
## many follow one another).
## Switches the tiers set:
##   follows      Follow Through: how hard the slash hits that follows a kill, as
##                a share of the first
##   full_turn    Crosscut: it goes all the way round
##   broad        how broad the slash is drawn
##   low_slash    Ankle Cut: every third slash goes low and takes legs
##   throws       Severance: its edge flies on as a wave. See SlashWave
##
## What only the wave needs: pierce (enemies it cuts), range, size, free_kills,
## cuts_walls, crossings (Endless Edge: how often it crosses the room), and for
## Fusions grows (Red Crescent), walls (Closing Walls) and both_sides (From Both
## Sides, see FarWave). With the "clean_cut" trait it cuts one more.

const _HEIGHT: float = 1.0
const _LOW_HEIGHT: float = 0.3
const _LOW_EVERY: int = 3
## Only the last slash of a volley pushes. Otherwise the first would throw the
## crowd out of the reach of those that follow.
const _CUT_FORCE: float = 4.0
const _HALF_ANGLE: float = 2.1
## Seconds between two slashes of one volley.
const _GAP: float = 0.15
const _LEAN: float = 0.16
const _WAVE_HALF_WIDTH: float = 1.5
## Waves that turn at walls. Any more fly the ordinary way.
const _MAX_ENDLESS: int = 6

var _slash_count: int = 0
## Slashes still owed from this volley, and the time until the next one.
var _owed: int = 0
var _next_slash: float = 0.0
var _way: Vector3 = Vector3.FORWARD


## Extra projectiles are further slashes.
func adds_projectiles() -> bool:
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if _owed <= 0:
		return
	_next_slash -= delta
	if _next_slash <= 0.0:
		_next_slash = _GAP
		_owed -= 1
		_slash(_count_slashes() - _owed - 1)


func _activate() -> bool:
	if not _take_aim():
		return false
	_owed = _count_slashes() - 1
	_next_slash = _GAP
	_slash(0)
	player.offense.report_cut(_way, self)
	return true


func _count_slashes() -> int:
	return int(value("slashes", 1.0)) + get_extra_count()


## Turns to the nearest enemy. False when nobody is close enough.
func _take_aim() -> bool:
	var target: Vector3 = Targeting.nearest_touching(self, global_position, _get_reach())
	if not Targeting.found(target) and is_on("throws"):
		target = Portals.aim(self, Targeting.nearest(self, global_position, value("range", 13.0)))
	if not Targeting.found(target):
		return false
	var way: Vector3 = (target - global_position).slide(Vector3.UP)
	if way.length_squared() > 0.0001:
		_way = way.normalized()
	return true


func _get_reach() -> float:
	return scaled_area(value("reach", 3.2))


## Slash `n` of the volley. Each goes the other way round than the last.
func _slash(n: int) -> void:
	if n > 0:
		_take_aim()
	set_share(n, int(value("slashes", 1.0)))
	_slash_count += 1
	var hit: HitInfo = _make_cut()
	if _owed > 0:
		hit.force = 0.0
	_sweep(hit)
	if is_on("throws"):
		launch(global_position + _way * _get_reach() * 0.7, _way)
	shot_share = 1.0


func _sweep(hit: HitInfo, may_follow: bool = true) -> void:
	var sweep: SeveringSweep = SeveringSweep.new()
	sweep.radius = _get_reach()
	sweep.half_angle = _HALF_ANGLE
	if is_on("full_turn"):
		sweep.half_angle = PI
	sweep.turn = -1.0
	if _slash_count % 2 == 1:
		sweep.turn = 1.0
	sweep.weight = value("broad", 1.0)
	sweep.school = BladePaint.of(self)
	sweep.lean = randf_range(0.5, 1.0) * _LEAN * sweep.turn
	add_child(sweep)
	sweep.start(_way, _get_height(hit), hit)
	_leave_line(sweep, hit)
	if may_follow and value("follows") > 0.0:
		sweep.ended.connect(_follow_through)
	SteelSparks.glint(self, global_position + _way * 1.6 + Vector3.UP * 1.2, 1.1, 5.0)
	Sfx.play(&"blade_sweep", -5.0)


## For the Searing Edge: the part of the sweep that lies ahead.
func _leave_line(sweep: SeveringSweep, hit: HitInfo) -> void:
	var span: float = minf(sweep.half_angle, PI * 0.5) * 2.0
	var middle: float = atan2(_way.z, _way.x)
	SearingEdgeRule.leave_arc(self, global_position + Vector3.UP * _get_height(hit), sweep.radius * 0.7, middle - span * 0.5, span, hit)


## Follow Through: the blade comes back once.
func _follow_through(kills: int) -> void:
	if kills <= 0:
		return
	_slash_count += 1
	shot_share = value("follows")
	_sweep(_make_cut(), false)
	shot_share = 1.0


func _make_cut() -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	if is_on("low_slash") and _slash_count % _LOW_EVERY == 0:
		hit.takes_leg = true
		hit.cut_height = SliceRules.CUT_AT_HIPS
	return hit


func _get_height(hit: HitInfo) -> float:
	if hit.takes_leg:
		return _LOW_HEIGHT
	return _HEIGHT


## Sends the edge flying as a wave. Summons that copy the cut call this too. See
## DeadCuts.
func launch(origin: Vector3, direction: Vector3) -> void:
	var hit: HitInfo = _make_cut()
	var wave: SlashWave = SlashWave.new()
	wave.max_hits = int(value("pierce", 1.0))
	wave.free_kills = int(value("free_kills"))
	wave.max_distance = value("range", 13.0) * player.offense.cut_length
	wave.cuts_walls = is_on("cuts_walls")
	wave.grows = value("grows")
	wave.leaves_walls = is_on("walls")
	wave.school = BladePaint.of(self)
	wave.half_width = scaled_area(_WAVE_HALF_WIDTH * value("size", 1.0))
	if player.traits.has(&"clean_cut"):
		wave.max_hits += 1
	if get_tree().get_nodes_in_group(SlashWave.ENDLESS_GROUP).size() < _MAX_ENDLESS:
		wave.crossings = maxi(int(value("crossings")), 1)
	wave.is_low = hit.takes_leg
	Level.of(self).add_child(wave)
	wave.launch(origin + Vector3.UP * _get_height(hit), direction, hit)
	if is_on("both_sides"):
		FarWave.send(self, wave, origin, direction, hit)
