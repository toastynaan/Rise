extends ManualSkill
## As One, the Deathblade's class skill. The player draws one long cut the
## way the camera looks, and every summon standing makes the same cut in
## the same direction at the same instant. At most three of the dead cut
## one enemy. With no army, four of the passing dead rise to swing.
##
## Values read from the data file: cooldown, damage, length, width (of the
## player's cut), dead_damage, dead_length, dead_width, life (seconds the
## risen dead stay).
##
## Traits handled here:
##   answering_cut            a second later shadows make the same cuts
##                            from the far end back
##   thousand_silent_blades   every open grave gives out one of the dead to
##                            swing, and the dead cut twice as far

const _DRAW_TIME: float = 0.3
## The summons are held this long after the cut, to finish the movement.
const _HOLD_TIME: float = 0.18
const _ANSWER_AFTER: float = 1.0
const _MAX_DEAD_CUTS: int = 3
const _RISEN: int = 4
const _RISEN_GAP: float = 1.7
const _FORCE: float = 5.0
const _HEIGHT: float = 1.05
const _SHADOW_COLOR: Color = Color(0.1, 0.04, 0.2)
const _HIT_STOP: float = 0.07
## The share of the strike's movement at which the blade comes down.
const _STRIKE_POSE: float = 0.62

var _army: ArmySim
var _direction: Vector3 = Vector3.FORWARD
var _swingers: Array[Summon] = []
## The ones ArmyBrain has to leave alone until the cut is over.
var _held: Array[Summon] = []
var _lines: ParallelCuts
var _draw_left: float = 0.0
var _hold_left: float = 0.0
var _answer_left: float = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if _draw_left > 0.0:
		_draw_left -= delta
		_raise_blades(1.0 - clampf(_draw_left / _DRAW_TIME, 0.0, 1.0))
		if _draw_left <= 0.0:
			_cut()
	elif _hold_left > 0.0:
		_hold_left -= delta
		if _hold_left <= 0.0:
			_let_go()
	if _answer_left > 0.0:
		_answer_left -= delta
		if _answer_left <= 0.0:
			_answer()


func _exit_tree() -> void:
	_let_go()


func _on_pressed() -> void:
	if _draw_left > 0.0 or HordeSim.find(self) == null:
		return
	_let_go()
	_army = ArmySim.find(self)
	_direction = SkillAim.get_flat_direction(player)
	_swingers.clear()
	if _army != null:
		_gather()
	_draw_left = _DRAW_TIME
	start_cooldown()
	Sfx.play(&"raise", -4.0)


## Everyone standing, and the dead that rise for this cut.
func _gather() -> void:
	for summon in _army.summons:
		if summon.is_up():
			_swingers.append(summon)
	if player.traits.has(&"thousand_silent_blades"):
		for grave in _army.graves.all.duplicate():
			if grave.is_open():
				_raise(grave.position)
				_army.graves.use(grave)
	if _swingers.is_empty():
		var side: Vector3 = _direction.cross(Vector3.UP)
		for n in _RISEN:
			var place: Vector3 = player.global_position + side * (n - (_RISEN - 1) * 0.5) * _RISEN_GAP * 1.4
			_raise(place if _army.horde.nav.is_walkable_at(place) else player.global_position)
	for summon in _swingers:
		if not summon.is_led:
			summon.is_led = true
			_held.append(summon)


## One of the passing dead climbs out, just in time for the cut.
func _raise(place: Vector3) -> void:
	var summon: Summon = _army.raise_passing(place, value("life", 5.0), definition.id)
	if summon != null:
		summon.state_age = maxf(Summon.RISE_TIME - _DRAW_TIME * 0.7, 0.0)
		_swingers.append(summon)


## Every arm goes up together, whatever the summon's own pace is.
func _raise_blades(share: float) -> void:
	for summon in _swingers:
		summon.face(_direction, 0.35)
		if summon.is_up():
			var type: SummonType = summon.type
			var pose: float = (type.wind_up + Summon.FOLLOW_THROUGH) * _STRIKE_POSE * share
			# Past its wind-up a strike has no blow of its own left to deal.
			if share >= 1.0:
				pose = maxf(pose, type.wind_up + 0.001)
			summon.strike_age = pose


func _cut() -> void:
	_hold_left = _HOLD_TIME
	var player_hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _FORCE)
	_lines = ParallelCuts.new(self, _direction)
	_lines.add(player.global_position, value("length", 14.0), player.stats.get_area_multiplier() * value("width", 1.6), player_hit, true)
	var length: float = value("dead_length", 8.0)
	if player.traits.has(&"thousand_silent_blades"):
		length *= 2.0
	for summon in _swingers:
		if summon.is_up() and _army.summons.has(summon):
			# It has just cut, so it does not copy this one.
			summon.copied_at = Engine.get_physics_frames()
			_lines.add(summon.position, length, value("dead_width", 0.9), _make_dead_hit(summon))
	_lines.strike(_MAX_DEAD_CUTS)
	_show()
	var start: Vector3 = player.global_position + Vector3.UP
	SearingEdgeRule.leave(self, start, start + _direction * value("length", 14.0), player_hit)
	player.offense.report_cut(_direction)
	if player.traits.has(&"answering_cut"):
		_answer_left = _ANSWER_AFTER


func _make_dead_hit(summon: Summon) -> HitInfo:
	var hit: HitInfo = _army.make_hit(summon, value("dead_damage", 28.0))
	hit.kind = HitInfo.Kind.CUT
	hit.cut_height = SliceRules.random_cut_height()
	hit.force = _FORCE
	hit.lift = 0.2
	hit.source = definition.id
	return hit


## Answering Cut: the same lines, from the far end back.
func _answer() -> void:
	_lines.turn_round()
	_lines.strike(_MAX_DEAD_CUTS)
	_show()
	if _army == null:
		return
	for place in _lines.get_starts():
		_army.renderer.show_phantom(SummonLooks.Look.SKELETON, place, _lines.direction, 1.0, _SHADOW_COLOR)


func _show() -> void:
	var level: Node = Level.of(self)
	var starts: PackedVector3Array = _lines.get_starts()
	var ends: PackedVector3Array = _lines.get_ends()
	for n in starts.size():
		GhostSlashes.add(self, starts[n] + Vector3.UP * _HEIGHT, ends[n] + Vector3.UP * _HEIGHT, 1.0 if n > 0 else 1.8)
	var middle: Vector3 = (starts[0] + ends[0]) * 0.5 + Vector3.UP * _HEIGHT
	SlashFlash.along(level, middle, _lines.direction, starts[0].distance_to(ends[0]) * 1.1, 0.1)
	BladeArc.spawn(level, starts[0] + Vector3.UP * 1.1, _lines.direction, _lines.direction.cross(Vector3.UP) + Vector3.UP * 0.35, 3.0)
	SteelSparks.glint(self, starts[0] + _lines.direction * 3.0 + Vector3.UP * 1.6, 3.0, 9.0)
	GameEvents.camera_shake_requested.emit(0.45)
	Sfx.play(&"judgement", -2.0)
	HitStop.stop(_HIT_STOP)


func _let_go() -> void:
	for summon in _held:
		summon.is_led = false
	_held.clear()
