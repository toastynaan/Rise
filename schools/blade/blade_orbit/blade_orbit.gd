extends Ability
## Blade Orbit (Blade). A slash races all the way round the swordsman and cuts
## everyone in the circle. It comes again and again.
##
##   blade_orbit.tres         its numbers, upgrades and forms
##   shared/blade_sweep.gd    one slash: whom it cuts, and when
##   orbit_blade.gd           a hanging sword, or a circling slash of blood, for
##                            two of the Fusion forms
##
## Values read from the data file: damage, cooldown, radius, slashes (how many
## follow one another).
## Switches the tiers set:
##   cuts_arrows  slashes cut arrows out of the air
##   rings        2 for the Outer Ring: each slash has a second one further out,
##                which goes the other way round
##   seeks        Homing Steel: with nobody in the circle, the slashes go round the
##                nearest enemies instead
##   blossom      Steel Blossom: every few seconds one opens wide and takes an arm,
##                and another comes back and takes a leg
##
##   court        Hovering Court, with Sword Dominion: in place of the slashes,
##                swords hang at the player's shoulders. See HoveringCourt
##   blood_blades with Crimson Edge: each kill adds a slash of blood that goes on
##                circling for a while. See BloodBlades
##   leaves_ring  Ring Left Behind, with Searing Edge: the slashes leave a whole
##                ring that stays where it was drawn
##   two_circles  Two Circles, with World Cut: every slash also goes round the
##                toughest enemy near. See TwoCircles
##
## With the "sword_dominion" trait the slashes leave the player and go round an
## active gravity well, twice as often.

const _HEIGHT: float = 1.0
const _CUT_FORCE: float = 2.5
const _TURN_TIME: float = 0.2
## Seconds between two slashes of one volley. All of them fit into this share of
## the cooldown.
const _GAP: float = 0.14
const _VOLLEY_SHARE: float = 0.7
## How much wider each further ring is than the one inside it.
const _RING_STEP: float = 0.9
const _SEEK_RANGE: float = 11.0
const _SEEK_SPREAD: float = 2.0
const _BLOSSOM_EVERY: float = 6.0
const _BLOSSOM_RADIUS: float = 8.0
const _BLOSSOM_TIME: float = 0.3
const _BLOSSOM_GAP: float = 0.4
## A slash can cut one arrow in this many seconds.
const _ARROW_PAUSE: float = 2.0
## With Searing Edge a line is left this often.
const _LINE_EVERY: float = 0.5
const _LINE_SWEEP: float = 1.6
## The swords of the court and the slashes of blood move as fast as the slashes
## come: this many radians, over the cooldown.
const _PACE: float = 4.5
const _BLOOD_REACH: float = 0.9

var _center: Vector3 = Vector3.ZERO
var _well: Node3D
var _slash_count: int = 0
## Slashes still owed from this volley, and the time until the next one.
var _owed: int = 0
var _next_slash: float = 0.0
## Where the slashes of this volley go round. Empty for the swordsman.
var _marks: Array[Vector3] = []
var _way: Vector3 = Vector3.FORWARD
var _blossom_wait: float = 0.6
## True when the slash that comes back is still owed.
var _is_open: bool = false
var _arrows_ready: float = 1.0
var _line_wait: float = 0.0
var _court: HoveringCourt
var _blood: BloodBlades


func _ready() -> void:
	# It is placed in world space, so that it can leave the player.
	top_level = true
	_center = player.global_position
	_court = HoveringCourt.new(player, self, _make_court_cut)
	_blood = BloodBlades.new(self)
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.agent_killed.connect(_on_killed)
	add_to_group(ArrowGuard.GROUP)


func _physics_process(delta: float) -> void:
	_well = _find_well()
	var goal: Vector3 = player.global_position
	if _well != null:
		goal = _well.global_position
		# Twice as often.
		_cooldown_left -= delta * get_rate()
	_center = _center.lerp(goal, 1.0 - exp(-14.0 * delta))
	global_position = _center
	super(delta)
	_line_wait -= delta
	_arrows_ready = minf(_arrows_ready + delta * _count_slashes() / _ARROW_PAUSE, _count_slashes())
	_step_volley(delta)
	_step_blossom(delta)
	_step_court(delta)
	_blood.step(_center, _get_radius(), _get_pace(), _BLOOD_REACH, delta, _cut_with_blood)


## Extra projectiles are further slashes.
func adds_projectiles() -> bool:
	return true


func _count_slashes() -> int:
	return int(value("slashes", 1.0)) + get_extra_count()


func _get_rings() -> int:
	return maxi(int(value("rings", 1.0)), 1)


func _get_radius() -> float:
	return scaled_area(value("radius", 2.6))


## The radius of everything it reaches.
func _get_reach() -> float:
	return _get_radius() * (1.0 + _RING_STEP * (_get_rings() - 1))


func _get_pace() -> float:
	return _PACE / value("cooldown", 1.6) * get_rate()


# --- The slashes --------------------------------------------------------------

func _activate() -> bool:
	if is_on("court") and _well == null:
		return false
	_marks.clear()
	var near: Vector3 = Targeting.nearest_touching(self, _center, _get_reach())
	if Targeting.found(near):
		_look_at(near)
	elif is_on("seeks"):
		for foe in BladeTargets.nearest(self, _center, _SEEK_RANGE, _count_slashes(), _SEEK_SPREAD):
			_marks.append(foe.get_position())
	if not Targeting.found(near) and _marks.is_empty() and not _has_far_circle():
		return false
	_owed = _count_slashes() - 1
	_next_slash = _get_gap()
	_slash(0)
	player.offense.report_cut(_way, self)
	return true


## Two Circles: somebody far away is reason enough.
func _has_far_circle() -> bool:
	return is_on("two_circles") and Targeting.found(TwoCircles.find(player))


func _look_at(place: Vector3) -> void:
	var way: Vector3 = (place - _center).slide(Vector3.UP)
	if way.length_squared() > 0.0001:
		_way = way.normalized()


func _get_gap() -> float:
	return minf(_GAP, value("cooldown", 1.6) / get_rate() * _VOLLEY_SHARE / _count_slashes())


func _step_volley(delta: float) -> void:
	if _owed <= 0:
		return
	_next_slash -= delta
	if _next_slash <= 0.0:
		_next_slash = _get_gap()
		_owed -= 1
		_slash(_count_slashes() - _owed - 1)


## Slash `n` of the volley. Each begins further round than the last.
func _slash(n: int) -> void:
	set_share(n, int(value("slashes", 1.0)))
	_slash_count += 1
	var hit: HitInfo = _make_cut()
	if _owed > 0:
		# Only the last one pushes. Otherwise the first would throw the crowd out
		# of the reach of those that follow.
		hit.force = 0.0
	var way: Vector3 = _way.rotated(Vector3.UP, TAU * n / _count_slashes())
	var radius: float = _get_radius()
	if not _marks.is_empty():
		_sweep(Level.of(self), _marks[n % _marks.size()], way, radius, hit)
	else:
		_sweep(self, _center, way, radius, hit)
		for ring in range(1, _get_rings()):
			var outer: BladeSweep = _sweep(self, _center, -way, radius * (1.0 + _RING_STEP * ring), hit, 1.0 - 2.0 * (ring % 2))
			outer.inner = radius * (1.0 + _RING_STEP * (ring - 1))
		_leave_line(way, hit)
	if is_on("two_circles"):
		var far: Vector3 = TwoCircles.find(player)
		if Targeting.found(far):
			TwoCircles.show_jump(player, _center + way * radius, far + way * radius)
			_sweep(Level.of(self), far, -way, radius, hit)
	shot_share = 1.0
	Sfx.play(&"blade_sweep", -6.0)


## One slash round `middle`. It goes wherever `parent` goes.
func _sweep(parent: Node, middle: Vector3, way: Vector3, radius: float, hit: HitInfo, turn: float = 1.0) -> BladeSweep:
	var sweep: BladeSweep = BladeSweep.new()
	sweep.radius = radius
	sweep.half_angle = PI
	sweep.turn = turn
	sweep.seconds = _TURN_TIME
	sweep.school = BladePaint.of(self)
	parent.add_child(sweep)
	sweep.global_position = middle + Vector3.UP * _HEIGHT
	sweep.start(way, hit)
	return sweep


func _make_cut() -> HitInfo:
	return make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)


## Searing Edge. The part of the slash that lies ahead, or the whole ring once for
## each flash.
func _leave_line(way: Vector3, hit: HitInfo) -> void:
	if _line_wait > 0.0:
		return
	_line_wait = _LINE_EVERY
	var middle: Vector3 = _center + Vector3.UP * _HEIGHT
	var from: float = atan2(way.z, way.x)
	if is_on("leaves_ring"):
		_line_wait = SearingEdgeRule.FUSE
		SearingEdgeRule.leave_arc(self, middle, _get_reach(), from, TAU, hit)
	else:
		SearingEdgeRule.leave_arc(self, middle, _get_radius(), from - _LINE_SWEEP * 0.5, _LINE_SWEEP, hit)


# --- What the forms add -------------------------------------------------------

## Steel Blossom. One wide slash goes out, and another comes back.
func _step_blossom(delta: float) -> void:
	if not is_on("blossom"):
		return
	_blossom_wait -= delta * get_rate()
	if _blossom_wait > 0.0:
		return
	if not _is_open and not Targeting.found(Targeting.nearest(self, _center, _BLOSSOM_RADIUS)):
		return
	var hit: HitInfo = _make_cut()
	hit.takes_arm = not _is_open
	hit.takes_leg = _is_open
	var turn: float = 1.0
	_blossom_wait = _BLOSSOM_GAP
	if _is_open:
		turn = -1.0
		_blossom_wait = _BLOSSOM_EVERY
	_is_open = not _is_open
	var sweep: BladeSweep = _sweep(self, _center, _way, scaled_area(_BLOSSOM_RADIUS), hit, turn)
	sweep.seconds = _BLOSSOM_TIME
	Sfx.play(&"judgement", -8.0)


## Hovering Court. The only form with swords.
func _step_court(delta: float) -> void:
	var swords: int = 0
	if is_on("court"):
		swords = _count_slashes() * _get_rings()
	_court.step(swords, _get_pace(), _get_radius(), delta)


func _make_court_cut() -> HitInfo:
	var hit: HitInfo = _make_cut()
	hit.damage *= HoveringCourt.DAMAGE_SCALE
	return hit


func _on_killed(death: DeathInfo) -> void:
	if is_on("blood_blades") and death.source == definition.id:
		_blood.add()


## Cuts from the player out to the circle, at one place of it.
func _cut_with_blood(angle: float) -> void:
	var hit: HitInfo = _make_cut()
	hit.wounds = 1
	var outward: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
	var moving: Vector3 = Vector3(-outward.z, 0.0, outward.x)
	Hits.strip(self, _center + outward * 0.5, _center + outward * _get_radius(), _BLOOD_REACH, hit, moving)


## Called by ArrowGuard. See there.
func try_cut_arrow(from: Vector3, direction: Vector3, length: float) -> float:
	if not is_on("cuts_arrows") or _arrows_ready < 1.0:
		return -1.0
	var to_center: Vector3 = (_center - from).slide(Vector3.UP)
	var radius: float = _get_radius()
	var along: float = to_center.dot(direction)
	if along < 0.0 or along > length + radius or (to_center - direction * along).length() > radius:
		return -1.0
	_arrows_ready -= 1.0
	var cut_at: float = maxf(along - radius, 0.0)
	SlashFlash.along(Level.of(self), from + direction * cut_at, direction.cross(Vector3.UP) + Vector3.UP, 1.8)
	Sfx.play(&"slash", 0.0)
	return cut_at


func _find_well() -> Node3D:
	if not player.traits.has(&"sword_dominion"):
		return null
	return get_tree().get_first_node_in_group(WellField.GROUP) as Node3D
