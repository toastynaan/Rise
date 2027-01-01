extends Ability
## Cleave (Blade). One heavy cut at the toughest enemy nearby. The tool for
## Brutes and bosses.
##
## Values read from the data file: damage, cooldown, range, splash (how
## wide the cut is), repeats (extra cuts after the first).
## Switches the tiers set:
##   follow     how many meters the cut goes on behind its target
##   headsman   a normal enemy it leaves Felled loses its head
##   finds_gap  it takes a piece of armor and always lands on an open side
##   chain      strikes in a row while each one kills
##   partner    Two Executioners, with Deathblade: a summon strikes the
##              target from the other side. See TwoExecutioners
##   axe        Frozen Axe, with Cold Steel: it looks for Frozen and Brittle
##              enemies first, Chills, and stays in the floor for this many
##              seconds. See StuckAxe
##   verdict    Thunder Verdict, with Storm Edge: the blade stays in its
##              target for this many seconds, and lightning drives it in
##              again. See DrivenBlades
##   kin        Next of Kin, with Death Warrant: right after a beheading it
##              strikes whoever is Condemned next. See NextOfKin
##   riposte    Riposte, with Shatterguard: it waits for a blow and lands on
##              whoever struck. See Riposte

const _CUT_FORCE: float = 5.0
const _REPEAT_DELAY: float = 0.22
const _CHAIN_DELAY: float = 0.1
## How close to the aim point something must be to count as the target.
const _TARGET_RADIUS: float = 1.1
const _FELLED_BELOW: float = 0.4
const _AXE_SHARE: float = 0.4
const _AXE_CHILL_TIME: float = 2.5
const _AXE_CHILL: float = 0.4

## Seconds until the next cut that is already owed. 0 when none is.
var _next_cut: float = 0.0
var _repeats_owed: int = 0
## Which cut of its row it is at, counted from 0.
var _cut_number: int = 0
var _strikes_left: int = 0
var _target: Vector3 = Vector3.ZERO
var _kin: NextOfKin = NextOfKin.new()
var _riposte: Riposte = Riposte.new()


func _physics_process(delta: float) -> void:
	super(delta)
	if is_on("kin") and player.offense.double_share <= 0.0:
		var next: Vector3 = _kin.find(self)
		if next.is_finite():
			_cut(next)
	if _next_cut <= 0.0:
		return
	_next_cut -= delta
	if _next_cut <= 0.0:
		_next_cut = 0.0
		_cut_and_plan()


## Extra projectiles are extra cuts, after its own.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	_target = Vector3.INF
	if is_on("riposte") and get_parent() == player.loadout:
		if not _riposte.may_cut(self):
			return false
		_target = _riposte.get_target()
	if not Targeting.found(_target):
		_target = _find_target()
	if not Targeting.found(_target):
		return false
	_repeats_owed = int(value("repeats")) + get_extra_count()
	_cut_number = 0
	_strikes_left = maxi(int(value("chain")), 1) - 1
	_cut_and_plan()
	return true


func _find_target() -> Vector3:
	if is_on("axe"):
		var iced: Vector3 = _find_iced()
		if Targeting.found(iced):
			return iced
	return Targeting.toughest(self, global_position, value("range", 7.0) * player.offense.cut_length)


## Brittle enemies first, then white ones, then any Frozen one. The nearest
## of its kind.
func _find_iced() -> Vector3:
	var reach: float = value("range", 7.0)
	var ice: IceRules = IceRules.find(self)
	var best: Vector3 = Vector3.INF
	var best_score: float = INF
	for boss in Hits.get_big_enemies(self):
		if ice.get_boss_ice(boss) != null and boss.get_flat_distance_to(global_position) <= reach + boss.radius:
			return boss.global_position
	var horde: HordeSim = HordeSim.find(self)
	for index in horde.query_circle(global_position, reach):
		if not ice.is_iced(index):
			continue
		var place: Vector3 = horde.get_agent_position(index)
		var score: float = place.distance_to(global_position)
		if not ice.is_brittle(index):
			score += reach if ice.steel != null and ice.steel.is_white(index) else reach * 2.0
		if score < best_score:
			best_score = score
			best = place
	return best


## Cuts the target, then books the next cut: on the next toughest enemy if
## this one died, or else an extra cut on the same spot.
func _cut_and_plan() -> void:
	set_share(_cut_number, 1 + int(value("repeats")))
	var did_kill: bool = _cut(_target)
	shot_share = 1.0
	if did_kill and _strikes_left > 0:
		_strikes_left -= 1
		var next: Vector3 = _find_target()
		if Targeting.found(next):
			_target = next
			_next_cut = _CHAIN_DELAY
			return
	if _repeats_owed > 0:
		_repeats_owed -= 1
		_cut_number += 1
		_next_cut = minf(_REPEAT_DELAY, value("cooldown", 1.0) / get_rate() / (_repeats_owed + 2))


## Returns true if the enemy it was aimed at died.
func _cut(target: Vector3) -> bool:
	var direction: Vector3 = target - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		direction = player.get_facing_direction()
	direction = direction.normalized()
	var radius: float = maxf(_TARGET_RADIUS, scaled_area(value("splash")))
	var hit: HitInfo = _make_cut()
	var victim: TargetMark = TargetMark.new(self, target)
	Hits.strip(self, target, target + direction * value("follow"), radius, hit, direction)
	var army: ArmySim = ArmySim.find(self)
	if is_on("partner") and army != null:
		TwoExecutioners.strike(army, target, direction, radius, _make_cut())
	_leave_lines(target, direction, radius, hit)
	if is_on("axe"):
		_plant_axe(target, direction)
	if is_on("verdict"):
		_leave_blade(target, direction)
	_show(target, direction, radius)
	player.offense.report_cut(direction, self)
	return victim.is_dead()


## Searing Edge. One line across the target, and one along the follow.
func _leave_lines(target: Vector3, direction: Vector3, radius: float, hit: HitInfo) -> void:
	var middle: Vector3 = target + Vector3.UP * 1.1
	var side: Vector3 = direction.cross(Vector3.UP) * maxf(radius, 1.5)
	SearingEdgeRule.leave(self, middle - side, middle + side, hit)
	SearingEdgeRule.leave(self, middle, middle + direction * value("follow"), hit)


func _leave_blade(target: Vector3, direction: Vector3) -> void:
	var rule: StormEdgeRule = StormEdgeRule.find(self)
	var foe: Foe = LightningTargets.nearest(self, target, _TARGET_RADIUS)
	if rule != null and foe != null:
		rule.blades.stab(foe, direction, _make_cut(), value("verdict"))


func _plant_axe(target: Vector3, direction: Vector3) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage") * _AXE_SHARE, 1.0)
	_chill(hit)
	StuckAxe.plant(self, target, direction, hit, value("axe"))


func _chill(hit: HitInfo) -> void:
	hit.status = Status.Kind.CHILLED
	hit.status_time = _AXE_CHILL_TIME
	hit.status_power = _AXE_CHILL


func _make_cut() -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	hit.finds_gap = is_on("finds_gap") or _riposte.is_on_tough
	if is_on("axe"):
		_chill(hit)
	if is_on("headsman"):
		hit.execute_below = maxf(hit.execute_below, _FELLED_BELOW)
		hit.kills_felled = true
		hit.cut_height = SliceRules.CUT_AT_NECK
		hit.cut_diagonal = false
	return hit


func _show(target: Vector3, direction: Vector3, radius: float) -> void:
	var level: Node = Level.of(self)
	var side: Vector3 = direction.cross(Vector3.UP)
	var middle: Vector3 = target + Vector3.UP * 1.1 - direction * 0.6
	# A narrow cut chops down. A wide one sweeps across.
	var slant: Vector3 = Vector3.DOWN + side * randf_range(-0.5, 0.5)
	if radius > 2.5:
		slant = side * signf(randf() - 0.5) + Vector3.UP * 0.2
	BladeArc.spawn(level, middle, direction, slant, maxf(radius, 1.8))
	if value("follow") > 0.0:
		var length: float = value("follow") + radius
		SlashFlash.along(level, middle + direction * length * 0.6, direction, length)
	SteelSparks.glint(self, middle, 1.8, 5.0)
	Sfx.play(&"cleave", -3.0)
