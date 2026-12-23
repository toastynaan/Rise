extends ManualSkill
## Ride the Lightning, the Stormrunner's class skill. The player leaps from
## body to body through up to eight enemies ahead, Shocked ones first. Each
## is struck and goes off. The player steps out behind the last one.
## Nothing can hurt them on the way.
##
## Values read from the data file: cooldown, damage, bodies, reach (of one
## leap), first_reach, status_power.
##
## Traits handled here:
##   lit_path            the way stays lit, and a second later thunder
##                       strikes along all of it, in order
##   two_places_at_once  see TwoPlaces

const _LEAP_TICKS: int = 4
const _GRACE: float = 0.35
const _BEHIND: float = 1.7
const _DASH: float = 6.0
## The player steps out at about their run speed.
const _END_SPEED: float = 7.0
const _CHEST: Vector3 = Vector3(0.0, 1.0, 0.0)
const _PATH_WAIT: float = 1.0
const _PATH_STEP: float = 0.09
const _PATH_RADIUS: float = 1.7
const _PATH_SHARE: float = 0.7

var _direction: Vector3 = Vector3.FORWARD
var _start: Vector3
var _from: Vector3
var _goal: Vector3
var _ticks_left: int = 0
var _is_riding: bool = false
var _is_last: bool = false
var _foe: Foe
var _struck: Dictionary = {}
var _path: Array[Vector3] = []


func _on_pressed() -> void:
	if _is_riding or HordeSim.find(self) == null:
		return
	_direction = SkillAim.get_flat_direction(player)
	_start = player.global_position
	_struck.clear()
	_path.assign([_start])
	_is_riding = true
	_is_last = false
	_foe = null
	(player.get_node("VisualRoot") as Node3D).hide()
	LightningFx.burst(self, _start, 1.6)
	Sfx.play(&"dash")
	start_cooldown()
	_choose_next(value("first_reach", 9.0))


func _exit_tree() -> void:
	if _is_riding:
		(player.get_node("VisualRoot") as Node3D).show()


func ignores_crowd() -> bool:
	return _is_riding


func blocks_jump() -> bool:
	return _is_riding


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if not _is_riding:
		return velocity
	if _ticks_left <= 0:
		return _direction * _END_SPEED
	return (_goal - player.global_position) / (_ticks_left * delta)


func after_move(_on_floor: bool) -> void:
	if not _is_riding:
		return
	player.health.block_damage_for(_GRACE)
	_ticks_left -= 1
	if _ticks_left < 0:
		_step_out()
	if _ticks_left != 0:
		return
	LightningBolts.draw(self, _from + _CHEST, player.global_position + _CHEST, 0.55, 0.3, 0.7)
	_path.append(player.global_position)
	if _is_last:
		return
	_strike()
	_choose_next(value("reach", 5.0))


## The next body ahead with a clear way to it, or the way out.
func _choose_next(reach: float) -> void:
	_from = player.global_position
	_ticks_left = _LEAP_TICKS
	var nav: NavGrid = HordeSim.find(self).nav
	var skip: Dictionary = _struck.duplicate()
	while _struck.size() < int(value("bodies", 8.0)):
		var next: Foe = LightningTargets.nearest(self, _from, reach, skip, true, _direction)
		if next == null:
			next = LightningTargets.nearest(self, _from, reach, skip, false, _direction)
		if next == null:
			break
		if nav.has_clear_line(_from, next.get_position()):
			_foe = next
			_goal = next.get_position()
			return
		skip[next.get_key()] = true
	_is_last = true
	_goal = _find_exit(nav)


## Behind the last body. A plain dash if there was nobody.
func _find_exit(nav: NavGrid) -> Vector3:
	var place: Vector3 = _from
	var way: float = _DASH if _struck.is_empty() else _BEHIND
	if _foe != null and _foe.get_boss() != null:
		way += _foe.get_boss().radius
	for n in ceili(way / 0.5):
		var next: Vector3 = place + _direction * 0.5
		if not nav.is_walkable_at(next) or not nav.has_clear_line(place, next):
			break
		place = next
		place.y = nav.height_at(place)
	return place


func _strike() -> void:
	_struck[_foe.get_key()] = true
	var shock: ShockRules = ShockRules.find(self)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	# The hit itself sets the charge off, so it brings none of its own.
	if not shock.is_foe_shocked(_foe):
		shock.shock_foe(_foe, hit.status_time, hit.status_power)
	hit.status = Status.Kind.NONE
	LightningFx.burst(self, _foe.get_position(), 1.1)
	_foe.strike(hit, _direction)
	Sfx.play(&"bolt", -9.0)


func _step_out() -> void:
	_is_riding = false
	(player.get_node("VisualRoot") as Node3D).show()
	LightningFx.burst(self, player.global_position, 2.0)
	LightningFx.flash(self, player.global_position, 8.0)
	GameEvents.camera_shake_requested.emit(0.3)
	TwoPlaces.leave(player, _start)
	if player.traits.has(&"lit_path"):
		_light_path()


func _light_path() -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _PATH_SHARE, 6.0)
	var radius: float = _PATH_RADIUS * player.stats.get_area_multiplier()
	for n in _path.size():
		var wait: float = _PATH_WAIT + n * _PATH_STEP
		ThunderLater.book(self, _path[n], wait, radius, hit)
		if n > 0:
			LightningBolts.draw(self, _path[n - 1] + Vector3.UP * 0.25, _path[n] + Vector3.UP * 0.25, 0.22, wait, 0.4)
