extends Ability
## Blade Orbit (Blade). Blades circle the player. Each one cuts everything
## between the player and itself as it sweeps round, so enemies pressed
## against the player are cut too.
##
##   blade_orbit.tres    its numbers, upgrades and forms
##   orbit_blade.gd      one blade and the ring it draws
##   look/               how that ring is painted
##
## Values read from the data file: blades, damage, radius, spin (radians
## per second), cooldown (seconds between two Steel Blossoms).
## Switches the tiers set:
##   cuts_arrows  each blade can cut an arrow out of the air
##   rings        2 for the Outer Ring: a second ring of as many blades
##                circles further out, the other way round
##   seeks        with nobody inside the circle, the blades fly out to the
##                nearest enemies, cut once and return
##   blossom      the circle opens wide and closes again. It takes an arm
##                on the way out and a leg on the way back
##
##   court        Hovering Court, with Sword Dominion: the blades hang at the
##                player's shoulders and fly at the fallen. See HoveringCourt
##   blood_blades with Crimson Edge: each kill adds a blade of blood to the
##                circle for a while. See BloodBlades
##   leaves_ring  Ring Left Behind, with Searing Edge: the lines the blades
##                leave join into one ring that stays where it was drawn
##   two_circles  Two Circles, with World Cut: each blade makes half of every
##                turn around the toughest enemy near. See TwoCircles
##
## With the "sword_dominion" trait the blades leave the player and
## circle an active gravity well, cutting twice as often.

## Half the width of the strip a blade cuts, in meters.
const _BLADE_REACH: float = 0.9
## The longest a blade waits between cuts, in seconds.
const _MAX_CUT_INTERVAL: float = 0.3
const _BLADE_HEIGHT: float = 1.0
const _CUT_FORCE: float = 3.0
## How much wider each further ring is than the one inside it.
const _RING_STEP: float = 0.9
const _BLOSSOM_TIME: float = 1.3
const _BLOSSOM_RADIUS: float = 8.0
const _BLOSSOM_SPIN: float = 2.5
const _SEEK_RANGE: float = 11.0
const _SEEK_EVERY: float = 0.9
## A blade that has cut an arrow needs this long to cut another.
const _ARROW_PAUSE: float = 2.0
## Attack speed turns the circle this much faster at most. The rest makes the
## blades hit harder.
const _MOST_SPIN: float = 2.0
## With Searing Edge a blade leaves a line this often.
const _LINE_EVERY: float = 0.5
const _LINE_SWEEP: float = 1.1
## The rings of one circle reach from each blade almost to the next, and never
## all the way round, in radians.
const _LONGEST_RING: float = 5.3
const _RING_SHARE: float = 0.94

var _blades: Array[OrbitBlade] = []
var _angle: float = 0.0
var _center: Vector3 = Vector3.ZERO
var _seek_wait: float = 0.0
## Counts down while the circle is opening and closing.
var _blossom_left: float = 0.0
var _blossom_radius: float = 0.0
var _blossom_cuts: CutOnce = CutOnce.new()
var _court: HoveringCourt
var _blood: BloodBlades
var _line_wait: float = 0.0
var _circles: TwoCircles


func _ready() -> void:
	# The blades are placed in world space so they can leave the player.
	top_level = true
	_center = player.global_position
	_court = HoveringCourt.new(player)
	_blood = BloodBlades.new(self)
	_circles = TwoCircles.new(player)
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.agent_killed.connect(_on_killed)
	add_to_group(ArrowGuard.GROUP)


func _physics_process(delta: float) -> void:
	super(delta)
	var well: Node3D = _find_well()
	var goal: Vector3 = player.global_position
	if well != null:
		goal = well.global_position
	_center = _center.lerp(goal, 1.0 - exp(-14.0 * delta))

	_keep_count()
	var spin: float = _get_spin()
	var radius: float = scaled_area(value("radius", 2.6))
	if _blossom_left > 0.0:
		radius = _step_blossom(radius, delta)
		spin *= _BLOSSOM_SPIN
	_angle += spin * delta
	var is_court: bool = is_on("court") and well == null and _blossom_left <= 0.0
	if is_court:
		_court.step(_blades, spin, radius, delta)
	else:
		if is_on("two_circles"):
			_circles.step(delta)
		_place_blades(radius)
	_blood.step(_center, radius, spin, _BLADE_REACH, _blossom_left > 0.0, delta, _cut_with_blood.bind(radius))
	_line_wait -= delta
	for blade in _blades:
		blade.arrow_wait -= delta
		if not blade.is_riding():
			blade.fly(delta, _make_flying_cut)
	if _blossom_left <= 0.0 and not is_court:
		_cut_with_blades(radius, delta, well != null)
		if is_on("seeks") and well == null:
			_seek(radius, delta)


## Extra projectiles are further blades.
func adds_projectiles() -> bool:
	return true


func get_overflow() -> float:
	return maxf(get_rate() / _MOST_SPIN, 1.0)


func _get_spin() -> float:
	return value("spin", 3.2) * minf(get_rate(), _MOST_SPIN)


## The cooldown is only used for the Steel Blossom.
func _activate() -> bool:
	if not is_on("blossom") or _blossom_left > 0.0:
		return false
	if not Targeting.found(Targeting.nearest(self, _center, _BLOSSOM_RADIUS)):
		return false
	_blossom_left = _BLOSSOM_TIME
	_blossom_radius = scaled_area(value("radius"))
	_blossom_cuts.forget()
	Sfx.play(&"judgement", -8.0)
	return true


func _on_upgraded() -> void:
	_keep_count()
	for blade in _blades:
		blade.paint(BladePaint.of(self))


## Extra projectiles come and go without an upgrade, so this is checked all
## the time.
func _keep_count() -> void:
	var wanted: int = (int(value("blades", 1.0)) + get_extra_count()) * _get_rings()
	while _blades.size() > wanted:
		_blades.pop_back().queue_free()
	while _blades.size() < wanted:
		var blade: OrbitBlade = OrbitBlade.new()
		add_child(blade)
		# Spread the first cuts out so the blades do not all cut on one tick.
		blade.cut_wait = _MAX_CUT_INTERVAL * _blades.size() / 6.0
		blade.paint(BladePaint.of(self))
		blade.grow(0.25)
		_blades.append(blade)


## Called by ArrowGuard. See there.
func try_cut_arrow(from: Vector3, direction: Vector3, length: float) -> float:
	if not is_on("cuts_arrows"):
		return -1.0
	var to_center: Vector3 = _center - from
	to_center.y = 0.0
	var radius: float = scaled_area(value("radius"))
	var along: float = to_center.dot(direction)
	if along < 0.0 or along > length + radius or (to_center - direction * along).length() > radius:
		return -1.0
	for blade in _blades:
		if blade.is_riding() and blade.arrow_wait <= 0.0:
			blade.arrow_wait = _ARROW_PAUSE
			var cut_at: float = maxf(along - radius, 0.0)
			SlashFlash.along(Level.of(self), from + direction * cut_at, direction.cross(Vector3.UP) + Vector3.UP, 1.8)
			Sfx.play(&"slash", 0.0)
			return cut_at
	return -1.0


func _get_rings() -> int:
	return maxi(int(value("rings", 1.0)), 1)


func _get_turn(ring: int) -> float:
	# Odd rings turn the other way.
	if ring % 2 == 1:
		return -1.0
	return 1.0


func _get_ring_radius(radius: float, ring: int) -> float:
	return radius * (1.0 + _RING_STEP * ring)


func _get_blade_angle(index: int) -> float:
	# Blades are dealt to the rings in turn.
	var rings: int = _get_rings()
	var per_ring: float = maxf(float(_blades.size()) / rings, 1.0)
	return _get_turn(index % rings) * _angle + TAU * floorf(float(index) / rings) / per_ring


## Where the circle of a blade is now. With Two Circles there are two.
func _get_center(index: int, radius: float) -> Vector3:
	if not is_on("two_circles") or _blossom_left > 0.0:
		return _center
	return _circles.get_center(index, _get_blade_angle(index), _center, radius)


func _place_blades(radius: float) -> void:
	var span: float = minf(TAU * _get_rings() / maxf(_blades.size(), 1.0) * _RING_SHARE, _LONGEST_RING)
	for index in _blades.size():
		_blades[index].span = span
		var ring: int = index % _get_rings()
		var ring_radius: float = _get_ring_radius(radius, ring)
		if _blossom_left > 0.0:
			ring_radius = radius
		_blades[index].ride(_get_center(index, ring_radius) + Vector3.UP * _BLADE_HEIGHT, ring_radius, _get_blade_angle(index), _get_turn(ring))


func _cut_with_blades(radius: float, delta: float, is_at_well: bool) -> void:
	for index in _blades.size():
		var blade: OrbitBlade = _blades[index]
		blade.cut_wait -= delta
		if blade.cut_wait > 0.0 or not blade.is_riding():
			continue
		var ring: int = index % _get_rings()
		var ring_radius: float = _get_ring_radius(radius, ring)
		# A blade cuts again once it has swept its own width, so nothing
		# in its path is skipped and nothing is cut twice in one pass.
		blade.cut_wait = minf(2.0 * _BLADE_REACH / (_get_spin() * ring_radius), _MAX_CUT_INTERVAL)
		if is_at_well:
			blade.cut_wait *= 0.5
		# The inner ring cuts from the player out. A further ring cuts
		# the band beyond the ring inside it.
		var inner: float = 0.5
		if ring > 0:
			inner = _get_ring_radius(radius, ring - 1)
		set_share(index / _get_rings(), int(value("blades", 1.0)))
		_cut_along(_get_blade_angle(index), _get_turn(ring), inner, ring_radius, _make_cut(), _get_center(index, ring_radius))
	shot_share = 1.0


## Cuts the strip along one blade's spoke. Bodies are pushed the way the
## blade moves.
func _cut_along(angle: float, turn: float, inner: float, outer: float, hit: HitInfo, center: Vector3 = _center) -> void:
	var outward: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
	var moving: Vector3 = Vector3(-outward.z, 0.0, outward.x) * turn
	if Hits.strip(self, center + outward * inner, center + outward * outer, _BLADE_REACH, hit, moving) > 0:
		player.offense.report_cut(moving, self)
		_leave_line(angle, turn, outer, hit, center)


## Searing Edge. One short arc behind a blade, or the whole ring once for
## each flash.
func _leave_line(angle: float, turn: float, outer: float, hit: HitInfo, center: Vector3) -> void:
	if _line_wait > 0.0:
		return
	_line_wait = _LINE_EVERY
	var middle: Vector3 = center + Vector3.UP * _BLADE_HEIGHT
	if not is_on("leaves_ring"):
		SearingEdgeRule.leave_arc(self, middle, outer, angle, -_LINE_SWEEP * turn, hit)
		return
	_line_wait = SearingEdgeRule.FUSE
	SearingEdgeRule.leave_arc(self, middle, _get_ring_radius(scaled_area(value("radius")), _get_rings() - 1), angle, TAU * turn, hit)


func _on_killed(death: DeathInfo) -> void:
	if is_on("blood_blades") and death.source == definition.id:
		_blood.add()


func _cut_with_blood(angle: float, radius: float) -> void:
	var hit: HitInfo = _make_cut()
	hit.wounds = 1
	_cut_along(angle, 1.0, 0.5, radius, hit)


func _make_cut() -> HitInfo:
	return make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)


## The cut of a blade that has flown out to someone.
func _make_flying_cut() -> HitInfo:
	var hit: HitInfo = _make_cut()
	if is_on("court"):
		hit.damage *= HoveringCourt.DAMAGE_SCALE
	return hit


## Sends the blades out when nobody is close enough to be cut.
func _seek(radius: float, delta: float) -> void:
	_seek_wait -= delta
	if _seek_wait > 0.0:
		return
	_seek_wait = _SEEK_EVERY
	var horde: HordeSim = HordeSim.find(self)
	var edge: float = _get_ring_radius(radius, _get_rings() - 1) + _BLADE_REACH
	if Targeting.found(Targeting.nearest_touching(self, _center, edge)):
		return
	var places: Array[Vector3] = []
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(_center) <= _SEEK_RANGE:
			places.append(enemy.global_position)
	if horde != null:
		for index in horde.query_circle(_center, _SEEK_RANGE):
			places.append(horde.get_agent_position(index))
	places.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return a.distance_squared_to(_center) < b.distance_squared_to(_center))
	var next: int = 0
	for blade in _blades:
		if next < places.size() and blade.is_riding():
			blade.fly_to(places[next] + Vector3.UP * _BLADE_HEIGHT)
			next += 1


## Opens the circle and closes it again. Returns the radius it has now.
func _step_blossom(radius: float, delta: float) -> float:
	var half: float = _BLOSSOM_TIME * 0.5
	var was_opening: bool = _blossom_left > half
	_blossom_left = maxf(_blossom_left - delta, 0.0)
	var is_opening: bool = _blossom_left > half
	if was_opening and not is_opening:
		# Everyone can be cut once more on the way back.
		_blossom_cuts.forget()
	var before: float = _blossom_radius
	_blossom_radius = lerpf(radius, scaled_area(_BLOSSOM_RADIUS), sin(PI * _blossom_left / _BLOSSOM_TIME))
	var hit: HitInfo = _make_cut()
	hit.takes_arm = was_opening
	hit.takes_leg = not was_opening
	var inner: float = minf(before, _blossom_radius) - _BLADE_REACH
	# Near its usual size the circle reaches all the way to the player.
	if minf(before, _blossom_radius) <= radius + 0.5:
		inner = 0.0
	_blossom_cuts.ring(self, _center, inner, maxf(before, _blossom_radius), hit)
	return _blossom_radius


func _find_well() -> Node3D:
	if not player.traits.has(&"sword_dominion"):
		return null
	return get_tree().get_first_node_in_group(WellField.GROUP) as Node3D
