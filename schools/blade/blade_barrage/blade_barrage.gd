extends Ability
## Blade Barrage (Blade). Swords form at the swordsman's shoulders and hang there
## with their points ahead. As soon as an enemy is in range they are shot, one
## after another. It starts with one sword.
##
##   blade_barrage.tres    its numbers, upgrades and forms
##   barrage_sword.gd      one sword: how it hangs, flies and breaks
##
## Values read from the data file: damage, cooldown, range, speed, swords, pierce
## (enemies one sword cuts), size (length of a blade).
## Switches the tiers set:
##   seeks         Seeking: swords turn after their target
##   pins          Greatswords: seconds a normal enemy is held where it was hit
##   salvo_every   Full Salvo: every so many volleys ...
##   salvo         ... has this many more swords
##
## Extra projectiles are further swords.

const _CUT_FORCE: float = 5.0
const _FLIES_PAST: float = 6.0
## Seconds between two swords of one volley, and how long one draws back first.
const _GAP: float = 0.055
const _DRAW_TIME: float = 0.09
## Where the swords hang, seen from the feet: to the side, up and behind. Each
## further pair stands a step behind the last, up to _ROW of them. Then comes a
## second row outside of the first.
const _PLACE: Vector3 = Vector3(0.75, 1.75, 0.0)
const _PLACE_STEP: Vector3 = Vector3(0.1, 0.16, 0.36)
const _ROW: int = 4
const _ROW_SIDE: float = 0.55
## While it waits a sword points ahead and up, so that one sees it from behind. It
## turns its point on the enemy as it draws back.
const _WAITS_UP: float = 0.62
const _SPREAD: float = 0.9
## Swords form during this last part of the cooldown.
const _FORM_SHARE: float = 0.55

var _swords: Array[BarrageSword] = []
var _volleys: int = 0
## True while a volley is being shot.
var _is_shooting: bool = false
var _foes: Array[Foe] = []
## The mouth of a portal that this volley goes into instead.
var _gate: Vector3 = Targeting.NONE
## How many of this volley have been shot.
var _shot_count: int = 0
var _own: int = 1
var _next_shot: float = 0.0


func adds_projectiles() -> bool:
	return true


func _exit_tree() -> void:
	for sword in _swords:
		if is_instance_valid(sword):
			sword.queue_free()
	_swords.clear()


func _physics_process(delta: float) -> void:
	super(delta)
	_form_swords()
	_hold_swords(delta)
	if not _is_shooting:
		return
	_next_shot -= delta
	if _next_shot <= 0.0:
		_next_shot = _GAP
		_shoot()


func _count_swords() -> int:
	var count: int = int(value("swords", 1.0)) + get_extra_count()
	if value("salvo_every") > 0.0 and (_volleys + 1) % int(value("salvo_every")) == 0:
		count += int(value("salvo"))
	return count


## They appear one after another while it loads.
func _form_swords() -> void:
	if _is_shooting:
		return
	var wanted: int = _count_swords()
	var loaded: float = clampf(1.0 - get_cooldown_ratio() / _FORM_SHARE, 0.0, 1.0)
	while _swords.size() < ceili(wanted * loaded):
		_add_sword()
	while _swords.size() > wanted:
		_swords.pop_back().vanish()


func _add_sword() -> void:
	var sword: BarrageSword = BarrageSword.new()
	sword.length = scaled_area(value("size", 1.3))
	sword.school = BladePaint.of(self)
	sword.speed = value("speed", 55.0)
	sword.max_distance = value("range", 15.0) + _FLIES_PAST
	sword.pierce = int(value("pierce", 1.0))
	sword.seeks = is_on("seeks")
	sword.pins = value("pins")
	Level.of(self).add_child(sword)
	sword.global_transform = Transform3D(Basis.looking_at(player.get_facing_direction(), Vector3.UP), _get_place(_swords.size()))
	sword.reset_physics_interpolation()
	_swords.append(sword)


func _hold_swords(delta: float) -> void:
	var ahead: Vector3 = player.get_facing_direction() + Vector3.UP * _WAITS_UP
	for n in _swords.size():
		var aim: Vector3 = _get_place(n + _shot_count) + ahead
		var drawn: float = 0.0
		var turn: int = n + _shot_count
		if _is_shooting:
			aim = _get_aim(turn)
			drawn = clampf(1.0 - (_next_shot + n * _GAP) / _DRAW_TIME, 0.0, 1.0)
		_swords[n].hang(_get_place(turn), aim, drawn, delta)


## The place of sword `n`: right and left in turn.
func _get_place(n: int) -> Vector3:
	var forward: Vector3 = player.get_facing_direction()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var side: float = 1.0 - 2.0 * (n % 2)
	var step: int = (n / 2) % _ROW
	var row: int = (n / 2) / _ROW
	var place: Vector3 = _PLACE + _PLACE_STEP * step + Vector3.RIGHT * _ROW_SIDE * row
	var bob: float = 0.05 * sin(Time.get_ticks_msec() * 0.003 + n * 1.3)
	return player.global_position + right * place.x * side + Vector3.UP * (place.y + bob) - forward * place.z


func _activate() -> bool:
	var wanted: int = _count_swords()
	_foes = BladeTargets.nearest(self, global_position, value("range", 15.0), wanted, _SPREAD)
	var first: Vector3 = Targeting.NONE
	if not _foes.is_empty():
		first = _foes[0].get_position()
	_gate = Portals.aim(self, first)
	if not Targeting.found(_gate):
		return false
	if _gate == first:
		_gate = Targeting.NONE
	_is_shooting = true
	while _swords.size() < wanted:
		_add_sword()
	_own = int(value("swords", 1.0))
	if wanted > _own + get_extra_count():
		_own += int(value("salvo"))
	_volleys += 1
	_shot_count = 0
	_next_shot = _DRAW_TIME
	player.offense.report_cut((_get_aim(0) - global_position).slide(Vector3.UP).normalized(), self)
	return true


## Where sword `n` of the volley flies to.
func _get_aim(n: int) -> Vector3:
	if Targeting.found(_gate):
		return _gate + Vector3.UP
	var foe: Foe = _foes[n % _foes.size()]
	return foe.get_position() + Vector3.UP * foe.get_body_scale()


func _shoot() -> void:
	if _swords.is_empty():
		_is_shooting = false
		_shot_count = 0
		return
	var sword: BarrageSword = _swords.pop_front()
	if not Targeting.found(_gate):
		sword.foe = _foes[_shot_count % _foes.size()]
	set_share(_shot_count, _own)
	sword.hit = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	shot_share = 1.0
	sword.launch(sword.global_position, _get_aim(_shot_count) - sword.global_position)
	_shot_count += 1
