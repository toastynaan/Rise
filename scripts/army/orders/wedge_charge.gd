class_name WedgeCharge
extends ArmyOrder
## Grave Commander, Raise Warrior's Mythic tier. One warrior becomes a giant
## in dark iron. Every 15 seconds it leads the other warriors in a wedge
## straight through the thickest group and back, cutting all in the way.
##
## Active with the "grave_commander" rule. See ArmySim.set_rule().

const _EVERY: float = 15.0
## Seconds until another warrior takes a fallen Commander's place.
const _PROMOTE_WAIT: float = 6.0
const _SPEED: float = 13.0
## How far past the group the wedge runs, in meters.
const _BEYOND: float = 6.0
const _RANGE: float = 14.0
const _ROW_GAP: float = 1.25
const _SIDE_GAP: float = 1.05
const _CUT_TICKS: int = 3
const _COMMANDER_REACH: float = 2.5
const _WARRIOR_REACH: float = 1.2
const _CUT_FORCE: float = 8.0
const _WARRIOR_DAMAGE: float = 14.0

var _wait: float = _EVERY * 0.4
var _promote_wait: float = 1.0
var _commander: Summon
var _is_charging: bool = false
var _is_returning: bool = false
var _tip: Vector3 = Vector3.ZERO
var _target: Vector3 = Vector3.ZERO
var _direction: Vector3 = Vector3.FORWARD
var _tick: int = 0
## Each warrior's place behind the tip: x to the side, y back.
var _slots: Dictionary = {}


func is_active() -> bool:
	return _is_charging


func get_pace() -> float:
	return 2.1


func is_strict() -> bool:
	return true


func step(delta: float) -> void:
	if not army.has_rule(&"grave_commander"):
		_is_charging = false
		return
	if _commander == null or not _commander.is_alive() or not army.summons.has(_commander):
		_is_charging = false
		_promote(delta)
		return
	if _is_charging:
		_charge(delta)
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.5
		_try_begin()


func get_place(summon: Summon) -> Vector3:
	if not _slots.has(summon):
		return Vector3.INF
	var slot: Vector2 = _slots[summon]
	return _tip - _direction * slot.y + _direction.cross(Vector3.UP) * slot.x


func _promote(delta: float) -> void:
	_promote_wait -= delta
	if _promote_wait > 0.0:
		return
	for summon in army.get_warriors():
		if summon.kind == ArmySim.Kind.WARRIOR:
			_promote_wait = _PROMOTE_WAIT
			_commander = summon
			army.change_kind(summon, ArmySim.Kind.COMMANDER)
			GraveFlash.spawn(Level.of(army), summon.position, 3.0, 1.2, Color(1.0, 0.68, 0.28))
			Sfx.play(&"boss_roar", -6.0)
			return


func _try_begin() -> void:
	var group: Vector3 = Targeting.densest(army, army.player.global_position, _RANGE, 3.0)
	if not Targeting.found(group) or not _commander.is_up():
		return
	var way: Vector3 = group - _commander.position
	way.y = 0.0
	if way.length() < 1.0:
		way = army.player.get_facing_direction()
	_direction = way.normalized()
	_tip = _commander.position
	_target = _find_end(group)
	_is_charging = true
	_is_returning = false
	_wait = _EVERY
	_slots.clear()
	_slots[_commander] = Vector2.ZERO
	var n: int = 0
	for summon in army.get_warriors():
		if summon != _commander:
			@warning_ignore("integer_division")
			var row: int = n / 2 + 1
			_slots[summon] = Vector2(row * _SIDE_GAP * (1.0 if n % 2 == 0 else -1.0), row * _ROW_GAP)
			n += 1
	Sfx.play(&"boss_roar", -9.0)


## Past the group, as far as the floor goes.
func _find_end(group: Vector3) -> Vector3:
	var nav: NavGrid = army.horde.nav
	var end: Vector3 = group
	for n in int(_BEYOND):
		var next: Vector3 = end + _direction
		if not nav.is_walkable_at(next):
			break
		end = next
	return end


func _charge(delta: float) -> void:
	if _is_returning:
		_target = army.player.global_position
	var way: Vector3 = _target - _tip
	way.y = 0.0
	if way.length() < (4.0 if _is_returning else 0.8):
		if _is_returning:
			_is_charging = false
			return
		_is_returning = true
		way = army.player.global_position - _tip
		way.y = 0.0
	_direction = _direction.slerp(way.normalized(), 0.25) if way.normalized().dot(_direction) > -0.95 else way.normalized()
	# The tip waits for the giant, so the wedge stays whole.
	if _tip.distance_to(_commander.position) < 3.5:
		_tip += way.normalized() * minf(_SPEED * delta, way.length())
	_tick += 1
	if _tick % _CUT_TICKS == 0:
		_cut_all()


func _cut_all() -> void:
	var n: int = 0
	for summon: Summon in _slots:
		n += 1
		if not summon.is_up():
			continue
		var is_tip: bool = summon == _commander
		# The giant cuts every time, the others in turn.
		@warning_ignore("integer_division")
		if not is_tip and (n + _tick / _CUT_TICKS) % 3 != 0:
			continue
		var hit: HitInfo = army.make_hit(summon, summon.type.contact_damage if is_tip else _WARRIOR_DAMAGE)
		hit.kind = HitInfo.Kind.CUT
		hit.cut_height = SliceRules.random_cut_height()
		hit.force = _CUT_FORCE
		hit.lift = 0.4
		if summon.strike_age < 0.0:
			summon.strike_age = 0.0
		Hits.circle(army, summon.position + _direction * 0.6, _COMMANDER_REACH if is_tip else _WARRIOR_REACH, hit)
	if _tick % 6 == 0:
		army.bones.dirt(_commander.position, 5, 4.0, 1.0)
