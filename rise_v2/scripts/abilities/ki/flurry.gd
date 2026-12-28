extends Ability
## Flurry (Ki). Fast punches at the nearest enemy. Every third is a heavy
## blow that knocks back everything in front, and for a moment after it
## nothing can hurt the player.
##
## Values read from the data file: damage, cooldown (time between punches),
## reach, combo (which punch is the heavy one), heavy (times the damage),
## heavy_reach, heavy_width, force, guard (seconds without harm).
##
## Switches set by tiers:
##   chain       most punches that follow a kill at once
##   back_kick   a kick clears the space behind after each heavy blow
##   arms        ghost arms, each punching a different enemy
##   last_punch  seconds until the fists turn white. The next heavy blow then
##               crosses the room. See LastPunch
##   bladed      Bladed Hands, with Empty Sword: punches are cuts and go for
##               whoever still stands. The heavy blow sweeps low and finishes
##               the Felled
##   racing      the punch after each heartbeat is heavy (Racing Fists,
##               Heartbeat)
##   bellows     light punches stoke a fire (Bellows, Dragon Fist)

const _PUNCH_WIDTH: float = 0.6
const _PUNCH_FORCE: float = 1.5
const _CHAIN_TICKS: int = 3
const _KICK_TICKS: int = 5
const _KICK_REACH: float = 3.0
const _KICK_WIDTH: float = 1.5
const _KICK_FORCE: float = 13.0
const _KICK_SHARE: float = 1.2
const _ARM_SHARE: float = 0.6
## Where the heavy blow of bladed hands cuts, as a share of a body.
const _LOW_CUT: float = 0.2
const _HEIGHT: Vector3 = Vector3(0.0, 1.2, 0.0)

var _punches: int = 0
var _side: float = 1.0
var _chain_left: int = 0
var _chain_wait: int = 0
var _kick_wait: int = 0
var _kick_way: Vector3
var _last_punch: LastPunch
var _arms: SixArms


func _on_upgraded() -> void:
	# A double's copy strikes with nothing but its own two fists.
	if get_parent() != player.loadout:
		return
	if is_on("last_punch") and _last_punch == null:
		_last_punch = LastPunch.new()
		_last_punch.ability = self
		add_child(_last_punch)
	if is_on("arms") and _arms == null:
		_arms = SixArms.new()
		_arms.player = player
		add_child(_arms)


func _physics_process(delta: float) -> void:
	super(delta)
	_chain_wait -= 1
	if _chain_left > 0 and _chain_wait <= 0:
		_chain_left -= 1
		_punch_next()
	if _kick_wait > 0:
		_kick_wait -= 1
		if _kick_wait == 0:
			_back_kick()


func _activate() -> bool:
	var foe: Foe = _find_target()
	if foe == null:
		return false
	_punches += 1
	var ki: KiRules = KiRules.find(self)
	var is_racing: bool = is_on("racing") and _claim_beat(foe)
	if _punches >= int(value("combo", 3.0)) or ki.is_all_heavy() or is_racing:
		if not is_racing:
			_punches = 0
		_heavy_blow(_way_to(foe), ki)
	else:
		_chain_left = int(value("chain"))
		_punch(foe)
	_punch_with_arms(foe)
	return true


## Racing Fists: true for the first punch after a beat of the heart.
func _claim_beat(foe: Foe) -> bool:
	var rule: HeartbeatRule = HeartbeatRule.find(self)
	if rule == null or get_parent() != player.loadout or not rule.claim_punch():
		return false
	BloodFx.tendril(self, global_position + _HEIGHT, foe.get_position() + _HEIGHT, 0.16)
	return true


func _punch_next() -> void:
	var foe: Foe = _find_target()
	if foe == null:
		_chain_left = 0
	else:
		_punch(foe)


## A kill lets the next punch of the chain follow at once.
func _punch(foe: Foe) -> void:
	var way: Vector3 = _way_to(foe)
	var place: Vector3 = foe.get_position()
	if is_on("bellows"):
		DragonFistRule.stoke(self, foe)
	foe.strike(make_hit(_get_kind(), value("damage"), _PUNCH_FORCE), way)
	_show(place, way, 1.0, false)
	if is_on("bladed"):
		SlashFlash.along(Level.of(self), place + _HEIGHT, way.cross(Vector3.UP) + Vector3.UP * 0.5 * _side, 1.9, SlashFlash.THICKNESS, Schools.School.KI)
		player.offense.report_cut(way, self)
	Sfx.play(&"impact", -9.0)
	_chain_wait = _CHAIN_TICKS
	if foe.is_alive():
		_chain_left = 0
	KiRules.find(self).note_punch(place, way)


func _heavy_blow(way: Vector3, ki: KiRules) -> void:
	var hit: HitInfo = make_hit(_get_kind(), value("damage") * value("heavy", 2.5), value("force", 10.0))
	if is_on("bladed"):
		hit.cut_height = _LOW_CUT
		hit.kills_felled = true
	if _last_punch != null and _last_punch.is_ready():
		way = _last_punch.strike(value("damage"))
	else:
		var reach: float = scaled_area(value("heavy_reach", 3.2))
		ki.open_blow(hit, global_position, way)
		Hits.strip(self, global_position, global_position + way * reach, scaled_area(value("heavy_width", 1.5)), hit, way)
		_show(global_position + way * reach, way, 2.0, true)
		if is_on("bladed"):
			_show_sweep(way, reach)
	ki.try_safe(value("guard", 0.2))
	ki.note_punch(global_position + way, way)
	if is_on("back_kick"):
		_kick_wait = _KICK_TICKS
		_kick_way = -way


func _get_kind() -> HitInfo.Kind:
	return HitInfo.Kind.CUT if is_on("bladed") else HitInfo.Kind.BLUNT


## The nearest in reach. Bladed hands leave the Felled for the heavy blow
## while anybody else stands there.
func _find_target() -> Foe:
	var reach: float = scaled_area(value("reach", 2.6))
	if is_on("bladed"):
		var horde: HordeSim = HordeSim.find(self)
		var felled: Dictionary = {}
		for index in horde.query_circle(global_position, reach + 1.0):
			if horde.bodies.has(index, HordeBodies.Flag.FELLED):
				felled[horde.agents.serials[index]] = true
		var standing: Foe = LightningTargets.nearest(self, global_position, reach, felled)
		if standing != null:
			return standing
	return LightningTargets.nearest(self, global_position, reach)


func _show_sweep(way: Vector3, reach: float) -> void:
	var center: Vector3 = global_position + Vector3.UP * 0.35
	BladeArc.spawn(Level.of(self), center, way, way.cross(Vector3.UP), reach, 2.4, Schools.School.KI)
	player.offense.report_cut(way, self)
	Sfx.play(&"slash", -8.0)


func _back_kick() -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _KICK_SHARE, _KICK_FORCE)
	var reach: float = scaled_area(_KICK_REACH)
	Hits.strip(self, global_position, global_position + _kick_way * reach, scaled_area(_KICK_WIDTH), hit, _kick_way)
	KiFx.punch(self, global_position + Vector3.UP * 0.9, global_position + _kick_way * reach + Vector3.UP * 0.9, 1.7, false)
	Sfx.play(&"cleave", -10.0)


## Each arm takes another side, so they strike all around.
func _punch_with_arms(first: Foe) -> void:
	var struck: Dictionary = {first.get_key(): true}
	var facing: Vector3 = _way_to(first)
	for n in int(value("arms")):
		var side: Vector3 = facing.rotated(Vector3.UP, PI * 0.25 + TAU * n / value("arms"))
		var foe: Foe = LightningTargets.nearest(self, global_position, scaled_area(value("reach", 2.6)) + 0.4, struck, false, side)
		if foe == null:
			continue
		struck[foe.get_key()] = true
		# A side effect, so that it can never be a heavy blow.
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _ARM_SHARE, _PUNCH_FORCE)
		hit.is_secondary = true
		KiFx.punch(self, global_position + SixArms.get_shoulder(n, facing), foe.get_position() + _HEIGHT, 0.9, false)
		foe.strike(hit, _way_to(foe))


func _show(to: Vector3, way: Vector3, size: float, is_heavy: bool) -> void:
	_side = -_side
	var shoulder: Vector3 = global_position + Vector3.UP * 1.35 + way.cross(Vector3.UP) * 0.3 * _side
	KiFx.punch(self, shoulder, Vector3(to.x, global_position.y + 1.2, to.z), size, is_heavy)


func _way_to(foe: Foe) -> Vector3:
	var way: Vector3 = RiftSpots.flat(foe.get_position() - global_position)
	return way.normalized() if way.length_squared() > 0.0001 else player.get_facing_direction()
