class_name ChainRun
extends Node
## One current that jumps from enemy to enemy, one jump each tick. Made by
## Chain Lightning, which sets the values and calls begin(). Frees itself.

const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)
const _THREAD_TIME: float = 1.2
## A chain that grows weaker never falls below this share of its strength.
const _WEAKEST: float = 0.4
## Sky bolts drawn when The Grid is struck. Everyone in the line is hit.
const _GRID_BOLTS: int = 9
const _GRID_WAIT: int = 10

var cast: ChainCast
var player: PlayerController
var hit: HitInfo
var jumps: int = 3
var jump_range: float = 4.5
var first_range: float = 12.0
var keep: float = 0.85
var peak: float = 3.0
var seeks: bool = false
## Red Conductor (Live Blood): enemies it can still reach along spilled
## blood, however far. See BloodCurrent.
var blood_left: int = 0

var _at: Vector3
## The one struck last. Null at the player.
var _last: Foe
var _base_damage: float
var _left: int = 0
## Jumps to Shocked enemies cost nothing, up to this many.
var _free_left: int = 0
var _is_done: bool = false
var _grid_wait: int = 0


## `from` is where the current starts, if not at the player: beside the far
## mouth of a portal.
func begin(first: Foe, from: Vector3 = Vector3.INF) -> void:
	cast.runs += 1
	_base_damage = hit.damage
	_at = from if from.is_finite() else player.global_position
	_left = jumps
	_free_left = jumps
	_strike(first)


func _physics_process(_delta: float) -> void:
	if _is_done:
		_grid_wait -= 1
		if _grid_wait <= 0:
			_strike_grid()
			queue_free()
		return
	if not _jump(Vector3.ZERO, jump_range) and not _close_circuit():
		_finish()


## Makes one jump. False when the current has run out.
func _jump(heading: Vector3, reach: float) -> bool:
	if blood_left > 0 and _follow_blood():
		return true
	if cast.living_left == 0 or (cast.living_left < 0 and _left <= 0 and _free_left <= 0):
		return false
	if cast.spirits != null and heading == Vector3.ZERO:
		_at = cast.spirits.cross(_at, reach, cast.struck)
	var next: Foe = null
	var is_free: bool = false
	if seeks and _free_left > 0:
		next = LightningTargets.nearest(player, _at, reach, cast.struck, true, heading)
		is_free = next != null
	if next == null and (_left > 0 or cast.living_left > 0):
		next = LightningTargets.nearest(player, _at, reach, cast.struck, false, heading)
	if next == null:
		return false
	if cast.living_left > 0:
		cast.living_left -= 1
	elif is_free:
		_free_left -= 1
	else:
		_left -= 1
	hit.damage = clampf(hit.damage * keep, _base_damage * _WEAKEST, _base_damage * peak)
	_strike(next)
	return true


func _follow_blood() -> bool:
	var next: Array = BloodCurrent.find_next(player, _at, cast.struck)
	if next.is_empty():
		return false
	blood_left -= 1
	BloodCurrent.show_way(player, next[1], 0.4, 0.3)
	_at = (next[0] as Foe).get_position()
	_strike(next[0])
	return true


func _strike(foe: Foe) -> void:
	var to: Vector3 = foe.get_position()
	var strength: float = hit.damage / maxf(_base_damage, 0.01)
	LightningBolts.draw(player, _at + _CHEST, to + _CHEST, clampf(0.28 * sqrt(strength), 0.2, 0.55), 0.2, 0.5)
	if cast.grid_hit != null:
		LightningBolts.draw(player, _at + _CHEST, to + _CHEST, 0.07, _THREAD_TIME, 0.0)
	LightningFx.sparks(player, to + _CHEST)
	cast.struck[foe.get_key()] = true
	cast.line.append(foe)
	if cast.wire_time > 0.0:
		_leave_wire(foe)
	var push: Vector3 = to - _at
	push.y = 0.0
	var plain: float = hit.damage
	if cast.spirits != null:
		hit.damage *= cast.spirits.get_strength()
	foe.strike(hit, push.normalized())
	hit.damage = plain
	_at = to


## Hot Wire.
func _leave_wire(foe: Foe) -> void:
	var plasma: PlasmaRule = PlasmaRule.find(self)
	if plasma != null and _last != null:
		plasma.join(_last, foe, cast.wire_time)
	_last = foe


## Leaps back to the player, then out to the side they came from. Once a
## cast.
func _close_circuit() -> bool:
	if not cast.has_circuit:
		return false
	cast.has_circuit = false
	var home: Vector3 = player.global_position
	var heading: Vector3 = home - _at
	heading.y = 0.0
	LightningBolts.draw(player, _at + _CHEST, home + _CHEST, 0.35, 0.22, 0.5)
	LightningFx.sparks(player, home + _CHEST)
	LightningFx.flash(player, home, 6.0, 0.7)
	_at = home
	_last = null
	_left = jumps
	_free_left = jumps
	return _jump(heading.normalized(), first_range)


func _finish() -> void:
	_is_done = true
	cast.runs -= 1
	if cast.runs <= 0 and cast.spirits != null:
		cast.spirits.finish(_at)
	if cast.runs > 0 or cast.grid_hit == null:
		queue_free()
		return
	_grid_wait = _GRID_WAIT


func _strike_grid() -> void:
	var every: int = maxi(ceili(float(cast.line.size()) / _GRID_BOLTS), 1)
	for n in cast.line.size():
		var foe: Foe = cast.line[n]
		var place: Vector3 = foe.get_position()
		if n % every == 0:
			LightningFx.strike(player, place, 1.2)
		foe.strike(cast.grid_hit, Vector3.ZERO)
	LightningFx.flash(player, _at, 12.0, 1.2)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"blast", -5.0)
